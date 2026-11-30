import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import '../../app/clock.dart';
import '../../app/l10n/l10n.dart';
import '../../app/theme/app_theme.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/simple_markdown.dart';
import '../../shared/widgets/skeleton.dart';
import 'card_actions.dart';
import 'card_speaker.dart';
import 'card_speech.dart';
import 'cards_providers.dart';
import 'fsrs_bridge.dart';
import 'review_queue.dart';

/// Uma revisão feita nesta sessão, para poder desfazer.
typedef _Answered = ({String cardId, CardSchedule previous, String logId});

/// Um passo na prática livre (em memória), para poder desfazer.
typedef _PracticeStep = ({String cardId, bool repeated});

/// Sessão de revisão de um escopo: tudo, um deck ([deckId]) ou uma tarefa
/// com as subtarefas ([taskId]).
///
/// Com [practice] ligado, estuda todos os cards ativos do escopo sem alterar
/// o agendamento FSRS. Com [reversed] ligado, exibe o verso como pergunta e a
/// frente como resposta.
class ReviewSessionPage extends ConsumerStatefulWidget {
  const ReviewSessionPage({
    this.deckId,
    this.taskId,
    this.practice = false,
    this.reversed = false,
    super.key,
  });

  final String? deckId;
  final String? taskId;
  final bool practice;
  final bool reversed;

  @override
  ConsumerState<ReviewSessionPage> createState() => _ReviewSessionPageState();
}

class _ReviewSessionPageState extends ConsumerState<ReviewSessionPage> {
  late final ReviewScope _scope = (
    deckId: widget.deckId,
    taskId: widget.taskId,
  );
  late bool _reversed = widget.reversed;

  /// Card na tela (fica fixo até ser respondido, mesmo que a fila mude).
  String? _currentId;
  DateTime? _shownAt;
  Map<Grade, CardSchedule>? _preview;

  /// Momento em que a prévia foi calculada: os intervalos dos botões são
  /// medidos a partir dele (e não do relógio que segue andando, senão
  /// "10 min" vira "9 min" um instante depois).
  DateTime? _previewAt;
  final List<_Answered> _history = [];

  /// Respondidos agora há pouco → agendamento de antes da resposta (para
  /// ignorar a cópia velha até o banco devolver a nova).
  final Map<String, CardSchedule> _justAnswered = {};

  /// Card cuja revisão foi desfeita (volta à tela fora da fila).
  String? _undoneId;
  bool _busy = false;

  // Estado em memória da prática livre (não grava no FSRS).
  List<String>? _practiceOrder;
  final List<_PracticeStep> _practiceHistory = [];
  int _practiceCompleted = 0;
  bool _practiceRevealed = false;

  /// Card cuja face inicial já foi lida automaticamente.
  String? _autoSpokenId;
  late final CardSpeaker _speaker;

  @override
  void initState() {
    super.initState();
    _speaker = ref.read(cardSpeakerProvider);
  }

  @override
  void dispose() {
    _speaker.stop();
    super.dispose();
  }

  fsrs.Scheduler? _scheduler;
  double? _schedulerRetention;

  fsrs.Scheduler _schedulerFor(double retention) {
    if (_scheduler == null || _schedulerRetention != retention) {
      _scheduler = buildScheduler(desiredRetention: retention);
      _schedulerRetention = retention;
    }
    return _scheduler!;
  }

  DateTime _now() => ref.read(clockProvider)();

  void _speakSide(Flashcard card, {required bool answer}) {
    final raw = ref.read(deckSpeechProvider(card.deckId));
    final speech = raw == null
        ? null
        : DeckSpeech.resolve(
            deckRaw: raw.deck,
            defaultRaw: raw.fallback,
            appLang: context.lang,
          );
    if (speech == null || !speech.auto) return;
    final showBackFirst = _reversed;
    final useBack = answer ? !showBackFirst : showBackFirst;
    final lang = useBack ? speech.back : speech.front;
    if (lang != null) {
      _speaker.speak(useBack ? card.back : card.front, lang);
    }
  }

  void _reveal(Flashcard card) {
    _speakSide(card, answer: true);
    if (widget.practice) {
      setState(() => _practiceRevealed = true);
      return;
    }
    final settings =
        ref.read(cardSettingsProvider).value ?? const CardSettings();
    final at = _now();
    setState(() {
      _previewAt = at;
      _preview = previewReview(
        _schedulerFor(settings.desiredRetention),
        CardSchedule.of(card),
        at,
      );
    });
  }

  Future<void> _answer(Flashcard card, Grade grade) async {
    if (_busy) return;
    final next = _preview![grade]!;
    // A revisão vale no instante da prévia (o resultado escolhido foi
    // calculado para ele).
    final now = _previewAt ?? _now();
    setState(() => _busy = true);
    final logId = await ref
        .read(cardsRepositoryProvider)
        .applyReview(
          cardId: card.id,
          next: next,
          rating: grade.value,
          reviewedAt: now,
          // Tempo de resposta: de quando o card apareceu até o toque.
          durationMs: _shownAt == null
              ? null
              : _now().difference(_shownAt!).inMilliseconds,
        );
    if (!mounted) return;
    setState(() {
      _history.add((
        cardId: card.id,
        previous: CardSchedule.of(card),
        logId: logId,
      ));
      _justAnswered[card.id] = CardSchedule.of(card);
      if (_undoneId == card.id) _undoneId = null;
      _currentId = null;
      _preview = null;
      _busy = false;
    });
  }

  void _practiceAdvance(Flashcard card, {required bool repeatLater}) {
    final order = _practiceOrder;
    if (order == null || order.isEmpty) return;
    _speaker.stop();
    setState(() {
      order.remove(card.id);
      if (repeatLater) {
        order.add(card.id);
      } else {
        _practiceCompleted++;
      }
      _practiceHistory.add((cardId: card.id, repeated: repeatLater));
      _practiceRevealed = false;
      _currentId = null;
      _autoSpokenId = null;
    });
  }

  void _practiceUndo() {
    final order = _practiceOrder;
    if (order == null || _practiceHistory.isEmpty) return;
    _speaker.stop();
    final last = _practiceHistory.removeLast();
    setState(() {
      if (last.repeated) {
        final idx = order.lastIndexOf(last.cardId);
        if (idx >= 0) order.removeAt(idx);
      } else if (_practiceCompleted > 0) {
        _practiceCompleted--;
      }
      order.insert(0, last.cardId);
      _practiceRevealed = false;
      _currentId = last.cardId;
      _autoSpokenId = null;
    });
  }

  void _practiceRestart(List<Flashcard> scopeCards) {
    _speaker.stop();
    setState(() {
      _practiceOrder = [for (final c in buildPracticeQueue(scopeCards)) c.id];
      _practiceHistory.clear();
      _practiceCompleted = 0;
      _practiceRevealed = false;
      _currentId = null;
      _autoSpokenId = null;
    });
  }

  Future<void> _undo() async {
    if (widget.practice) {
      _practiceUndo();
      return;
    }
    if (_history.isEmpty || _busy) return;
    final last = _history.removeLast();
    setState(() => _busy = true);
    await ref
        .read(cardsRepositoryProvider)
        .undoReview(
          cardId: last.cardId,
          previous: last.previous,
          logId: last.logId,
        );
    if (!mounted) return;
    setState(() {
      // O agendamento restaurado é igual ao "de antes": não é cópia velha.
      _justAnswered.remove(last.cardId);
      _undoneId = last.cardId;
      _currentId = last.cardId;
      _shownAt = _now();
      _preview = null;
      _busy = false;
    });
  }

  Future<void> _editCurrentCard(Flashcard card) async {
    await _speaker.stop();
    if (!mounted) return;
    await editCardFlow(context, ref, card);
  }

  Future<void> _suspendCurrentCard(Flashcard card) async {
    if (_busy) return;
    final repo = ref.read(cardsRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    await _speaker.stop();
    await repo.saveCard(card.copyWith(suspended: true));
    if (!mounted) return;
    setState(() {
      if (_undoneId == card.id) _undoneId = null;
      _practiceOrder?.remove(card.id);
      _practiceRevealed = false;
      _currentId = null;
      _preview = null;
    });
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.cardSuspended),
          action: SnackBarAction(
            label: l10n.actionUndo,
            onPressed: () => repo.saveCard(card.copyWith(suspended: false)),
          ),
        ),
      );
  }

  void _toggleReversed() {
    _speaker.stop();
    setState(() {
      _reversed = !_reversed;
      _autoSpokenId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scopeCardsAsync = ref.watch(scopeCardsProvider(_scope));
    final scopeCards = scopeCardsAsync.value ?? const <Flashcard>[];
    final queue = widget.practice
        ? null
        : ref.watch(reviewQueueProvider(_scope));
    final now = ref.watch(reviewNowProvider);

    if (widget.practice) {
      if (scopeCardsAsync.hasValue && _practiceOrder == null) {
        _practiceOrder = [for (final c in buildPracticeQueue(scopeCards)) c.id];
      }
      final byId = {
        for (final c in scopeCards)
          if (!c.suspended) c.id: c,
      };
      final order = _practiceOrder;
      order?.removeWhere((id) => !byId.containsKey(id));
      final activeCard = order == null || order.isEmpty
          ? null
          : byId[order.first];
      final canUndo = _practiceHistory.isNotEmpty;

      return Scaffold(
        appBar: AppBar(
          title: Text(l10n.reviewPracticeTitle),
          actions: [
            IconButton(
              tooltip: l10n.reviewUndoLast,
              icon: const Icon(AppIcons.undo),
              onPressed: canUndo ? _undo : null,
            ),
            if (activeCard != null)
              PopupMenuButton<String>(
                tooltip: l10n.cardOptions,
                onSelected: (v) => switch (v) {
                  'inverter' => _toggleReversed(),
                  'editar' => _editCurrentCard(activeCard),
                  'suspender' => _suspendCurrentCard(activeCard),
                  _ => null,
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'inverter',
                    child: Text(l10n.reviewToggleReversed),
                  ),
                  PopupMenuItem(value: 'editar', child: Text(l10n.cardEdit)),
                  PopupMenuItem(
                    value: 'suspender',
                    child: Text(l10n.cardSuspend),
                  ),
                ],
              ),
          ],
        ),
        body: scopeCardsAsync.when(
          loading: () => const SkeletonList(),
          error: (_, _) =>
              EmptyState(icon: AppIcons.error, message: l10n.reviewLoadError),
          data: (cards) {
            final card = activeCard;
            if (card == null) {
              return _Done(
                reviewed: _practiceCompleted,
                nextSoon: null,
                now: now,
                practice: true,
                onRestart: buildPracticeQueue(cards).isEmpty
                    ? null
                    : () => _practiceRestart(cards),
              );
            }
            if (card.id != _currentId) {
              _currentId = card.id;
              _practiceRevealed = false;
            }
            final speech =
                effectiveSpeech(ref, card.deckId, context.lang) ??
                DeckSpeech.off;
            final promptLang = _reversed ? speech.back : speech.front;
            final promptText = _reversed ? card.back : card.front;
            if (speech.auto &&
                promptLang != null &&
                _autoSpokenId != card.id &&
                !_practiceRevealed) {
              _autoSpokenId = card.id;
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _speaker.speak(promptText, promptLang),
              );
            }
            return _CardView(
              card: card,
              speech: speech,
              reviewed: _practiceCompleted,
              remaining: order!.length,
              preview: null,
              previewAt: now,
              busy: false,
              practice: true,
              practiceRevealed: _practiceRevealed,
              reversed: _reversed,
              onReveal: () => _reveal(card),
              onAnswer: (_) {},
              onPracticeAgain: () => _practiceAdvance(card, repeatLater: true),
              onPracticeNext: () => _practiceAdvance(card, repeatLater: false),
            );
          },
        ),
      );
    }

    final queueList = queue!.value;
    if (queueList != null) {
      // Esquece as cópias velhas assim que o banco devolve a nova.
      _justAnswered.removeWhere(
        (id, before) =>
            scopeCards.any((c) => c.id == id && CardSchedule.of(c) != before),
      );
    }
    final activeCard = queueList == null
        ? null
        : pickCurrentCard(
            queue: queueList,
            scopeCards: scopeCards,
            currentId: _currentId,
            undoneId: _undoneId,
            justAnswered: _justAnswered,
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reviewSessionTitle),
        actions: [
          IconButton(
            tooltip: l10n.reviewUndoLast,
            icon: const Icon(AppIcons.undo),
            onPressed: _history.isEmpty || _busy ? null : _undo,
          ),
          if (activeCard != null)
            PopupMenuButton<String>(
              tooltip: l10n.cardOptions,
              onSelected: (v) => switch (v) {
                'inverter' => _toggleReversed(),
                'editar' => _editCurrentCard(activeCard),
                'suspender' => _suspendCurrentCard(activeCard),
                _ => null,
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'inverter',
                  child: Text(l10n.reviewToggleReversed),
                ),
                PopupMenuItem(value: 'editar', child: Text(l10n.cardEdit)),
                PopupMenuItem(
                  value: 'suspender',
                  child: Text(l10n.cardSuspend),
                ),
              ],
            ),
        ],
      ),
      body: queue.when(
        loading: () => const SkeletonList(),
        error: (_, _) =>
            EmptyState(icon: AppIcons.error, message: l10n.reviewLoadError),
        data: (queue) {
          final card = activeCard;
          if (card == null) {
            return _Done(
              reviewed: _history.length,
              nextSoon: nextDueSoon(scopeCards, now),
              now: now,
            );
          }
          if (card.id != _currentId) {
            _currentId = card.id;
            _shownAt = _now();
            _preview = null;
          }
          final speech =
              effectiveSpeech(ref, card.deckId, context.lang) ?? DeckSpeech.off;
          final promptLang = _reversed ? speech.back : speech.front;
          final promptText = _reversed ? card.back : card.front;
          if (speech.auto &&
              promptLang != null &&
              _autoSpokenId != card.id &&
              _preview == null) {
            _autoSpokenId = card.id;
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _speaker.speak(promptText, promptLang),
            );
          }
          final remaining =
              queue
                  .where(
                    (c) => c.id != card.id && !_justAnswered.containsKey(c.id),
                  )
                  .length +
              1;
          return _CardView(
            card: card,
            speech: speech,
            reviewed: _history.length,
            remaining: remaining,
            preview: _preview,
            previewAt: _previewAt ?? now,
            busy: _busy,
            reversed: _reversed,
            onReveal: () => _reveal(card),
            onAnswer: (grade) => _answer(card, grade),
          );
        },
      ),
    );
  }
}

class _CardView extends StatelessWidget {
  const _CardView({
    required this.card,
    required this.speech,
    required this.reviewed,
    required this.remaining,
    required this.preview,
    required this.previewAt,
    required this.busy,
    required this.onReveal,
    required this.onAnswer,
    this.practice = false,
    this.practiceRevealed = false,
    this.reversed = false,
    this.onPracticeAgain,
    this.onPracticeNext,
  });

  final Flashcard card;
  final DeckSpeech speech;

  /// Avaliados nesta sessão (para a barra de progresso).
  final int reviewed;
  final int remaining;
  final Map<Grade, CardSchedule>? preview;
  final DateTime previewAt;
  final bool busy;
  final bool practice;
  final bool practiceRevealed;
  final bool reversed;
  final VoidCallback onReveal;
  final ValueChanged<Grade> onAnswer;
  final VoidCallback? onPracticeAgain;
  final VoidCallback? onPracticeNext;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final space = context.space;
    final revealed = practice ? practiceRevealed : preview != null;
    final promptText = reversed ? card.back : card.front;
    final answerText = reversed ? card.front : card.back;
    final promptLang = reversed ? speech.back : speech.front;
    final answerLang = reversed ? speech.front : speech.back;
    final promptTooltip = reversed ? l10n.speakBack : l10n.speakFront;
    final promptSlowTooltip = reversed
        ? l10n.speakBackSlow
        : l10n.speakFrontSlow;
    final answerTooltip = reversed ? l10n.speakFront : l10n.speakBack;
    final answerSlowTooltip = reversed
        ? l10n.speakFrontSlow
        : l10n.speakBackSlow;

    final metaParts = <String>[
      '$remaining ${remaining == 1 ? l10n.reviewRemainingSingular : l10n.reviewRemainingPlural}',
      if (practice)
        l10n.reviewPracticeBanner
      else if (isNewCard(card))
        l10n.reviewCardNew,
      if (reversed) l10n.reviewReversedBadge,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Progresso da sessão, fino.
        LinearProgressIndicator(
          value: reviewed / (reviewed + remaining),
          minHeight: 3,
          semanticsLabel: l10n.reviewProgressSemantics,
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(space.page, space.md, space.page, 0),
          child: Text(
            metaParts.join(' · '),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(space.xl),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: space.xl,
                  vertical: space.xxl,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: context.radius.xlAll,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SimpleMarkdown(
                      promptText,
                      style: theme.textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    if (promptLang case final lang?)
                      Center(
                        child: SpeakButton(
                          text: promptText,
                          lang: lang,
                          tooltip: promptTooltip,
                          slowTooltip: promptSlowTooltip,
                        ),
                      ),
                    if (revealed) ...[
                      Divider(height: space.xxxl),
                      SimpleMarkdown(
                        answerText,
                        style: context.type.reading,
                        textAlign: TextAlign.center,
                      ),
                      if (answerLang case final lang?)
                        Center(
                          child: SpeakButton(
                            text: answerText,
                            lang: lang,
                            tooltip: answerTooltip,
                            slowTooltip: answerSlowTooltip,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(space.md, 0, space.md, space.md),
            child: !revealed
                ? FilledButton(
                    onPressed: onReveal,
                    child: Text(l10n.reviewShowAnswer),
                  )
                : practice
                ? Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onPracticeAgain,
                          child: Text(l10n.reviewPracticeAgain),
                        ),
                      ),
                      SizedBox(width: space.sm),
                      Expanded(
                        child: FilledButton(
                          onPressed: onPracticeNext,
                          child: Text(l10n.reviewPracticeNext),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      for (final grade in Grade.values)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: space.xxs,
                            ),
                            child: _GradeButton(
                              grade: grade,
                              interval: preview![grade]!.due.difference(
                                previewAt,
                              ),
                              onPressed: busy ? null : () => onAnswer(grade),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _GradeButton extends StatelessWidget {
  const _GradeButton({
    required this.grade,
    required this.interval,
    required this.onPressed,
  });

  final Grade grade;
  final Duration interval;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // As 4 cores semânticas das notas (Errei, Difícil, Bom, Fácil).
    final tones = context.palette.grade(grade.value);
    final (bg, fg) = (tones.tint, tones.onTint);
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        padding: EdgeInsets.symmetric(
          vertical: context.space.sm,
          horizontal: context.space.xs,
        ),
      ),
      onPressed: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            grade.labelFor(l10n),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            formatInterval(interval, lang: context.lang),
            style: context.text.labelSmall!.tabular.copyWith(
              color: fg.withValues(alpha: 0.8),
            ),
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({
    required this.reviewed,
    required this.nextSoon,
    required this.now,
    this.practice = false,
    this.onRestart,
  });

  final int reviewed;
  final DateTime? nextSoon;
  final DateTime now;
  final bool practice;
  final VoidCallback? onRestart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final soon = nextSoon;
    if (soon != null) {
      final minutes = (soon.difference(now).inSeconds / 60).ceil();
      return EmptyState(
        icon: AppIcons.breakTime,
        message: l10n.reviewNextCardSoon(minutes <= 1 ? 1 : minutes),
      );
    }
    return EmptyState(
      icon: AppIcons.celebrate,
      message: reviewed == 0
          ? (practice ? l10n.reviewPracticeEmpty : l10n.reviewNothingDueDot)
          : l10n.reviewAllDone(
              reviewed,
              reviewed == 1 ? l10n.unitCard : l10n.unitCards,
            ),
      action: onRestart == null
          ? null
          : OutlinedButton(
              onPressed: onRestart,
              child: Text(l10n.reviewPracticeRestart),
            ),
    );
  }
}
