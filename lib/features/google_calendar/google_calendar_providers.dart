import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/clock.dart';
import '../../core/dates.dart';
import '../../data/providers.dart';
import '../calendar/calendar_entries.dart';
import '../calendar/calendar_providers.dart';
import '../sync/application/account_controller.dart';
import '../sync/data/google_account.dart';
import '../tasks/task_providers.dart';
import 'data/google_calendar_api.dart';
import 'data/google_calendar_cache.dart';
import 'domain/google_event.dart';

/// Ajustes do Google Agenda. Os `calendar.` são só deste aparelho; o que já
/// foi importado sincroniza, para não entrar duas vezes.
abstract final class GoogleCalendarKeys {
  static const enabled = 'calendar.google.enabled';

  /// Agendas ligadas ou desligadas à mão: JSON `{id: true|false}`.
  static const visible = 'calendar.google.visible';

  /// `google.import.<id do evento ou da série>` = `<id da tarefa>|<dia>`.
  static const importPrefix = 'google.import.';
}

final googleCalendarApiProvider = Provider<GoogleCalendarApi>((ref) {
  final accounts = ref.watch(googleAccountApiProvider);
  return HttpGoogleCalendarApi(
    client: () async {
      final account = (await ref.read(accountProvider.future)).account;
      if (account == null) {
        throw const AccountAuthException('Conecte uma conta Google.');
      }
      return accounts.calendarClient(account);
    },
    onUnauthorized: accounts.invalidateCalendarToken,
  );
});

final googleCalendarCacheProvider = Provider<GoogleCalendarCache>(
  (ref) => FileGoogleCalendarCache(getApplicationSupportDirectory),
);

class GoogleCalendarState {
  const GoogleCalendarState({
    this.accountId,
    this.enabled = false,
    this.loading = false,
    this.problem,
    this.calendars = const [],
    this.choices = const {},
    this.years = const {},
  });

  /// Conta conectada (`null`: sem conta, não há o que ligar).
  final String? accountId;
  final bool enabled;
  final bool loading;
  final GoogleCalendarProblem? problem;
  final List<GoogleCalendarInfo> calendars;
  final Map<String, bool> choices;
  final Map<int, GoogleYear> years;

  /// Mostrada: o que a pessoa escolheu ou, sem escolha, como está no Google.
  bool shows(GoogleCalendarInfo c) => choices[c.id] ?? c.selected;

  /// Quando o ano atual foi buscado.
  DateTime? updatedAt(DateTime now) => years[now.year]?.fetchedAt;

  GoogleCalendarState copyWith({
    bool? enabled,
    bool? loading,
    GoogleCalendarProblem? Function()? problem,
    List<GoogleCalendarInfo>? calendars,
    Map<String, bool>? choices,
    Map<int, GoogleYear>? years,
  }) => GoogleCalendarState(
    accountId: accountId,
    enabled: enabled ?? this.enabled,
    loading: loading ?? this.loading,
    problem: problem == null ? this.problem : problem(),
    calendars: calendars ?? this.calendars,
    choices: choices ?? this.choices,
    years: years ?? this.years,
  );
}

final googleCalendarProvider =
    AsyncNotifierProvider<GoogleCalendarController, GoogleCalendarState>(
      GoogleCalendarController.new,
    );

/// Busca os eventos por ano, conforme a pessoa navega, e os guarda no
/// aparelho. Nunca escreve no Google.
class GoogleCalendarController extends AsyncNotifier<GoogleCalendarState> {
  static const _freshFor = Duration(minutes: 15);

  /// Anos longe de agora mudam pouco.
  static const _farFreshFor = Duration(days: 1);
  static const _retryAfter = Duration(minutes: 1);

  final _wanted = <int>{};
  Future<void>? _running;
  DateTime? _failedAt;

  DateTime get _now => ref.read(clockProvider)();

  @override
  Future<GoogleCalendarState> build() async {
    _wanted.clear();
    _running = null;
    _failedAt = null;
    final settings = ref.watch(settingsRepositoryProvider);
    final cache = ref.watch(googleCalendarCacheProvider);
    final accountId = await ref.watch(
      accountProvider.selectAsync((s) => s.account?.id),
    );
    final on = await settings.getString(GoogleCalendarKeys.enabled) == 'true';
    if (accountId == null) {
      if (on) {
        // Desconectou a conta: os eventos dela saem do aparelho.
        await settings.setString(GoogleCalendarKeys.enabled, 'false');
        await cache.clear();
      }
      return const GoogleCalendarState();
    }
    final data = on ? await cache.read() : null;
    // Quem só abre os Ajustes também vê os eventos chegarem.
    if (on) unawaited(Future(() => ref.mounted ? onResume() : null));
    final mine = data?.accountId == accountId ? data : null;
    return GoogleCalendarState(
      accountId: accountId,
      enabled: on,
      calendars: mine?.calendars ?? const [],
      years: mine?.years ?? const {},
      choices: _decodeChoices(
        await settings.getString(GoogleCalendarKeys.visible),
      ),
    );
  }

  static Map<String, bool> _decodeChoices(String? text) {
    if (text == null || text.isEmpty) return const {};
    return {
      for (final e in (jsonDecode(text) as Map).entries)
        e.key as String: e.value == true,
    };
  }

  /// Pede a permissão de leitura e liga. Lança [AccountAuthException].
  Future<void> enable() async {
    final settings = ref.read(settingsRepositoryProvider);
    final accounts = ref.read(googleAccountApiProvider);
    final account = (await ref.read(accountProvider.future)).account;
    if (account == null) return;
    final before = await future;
    state = AsyncData(before.copyWith(loading: true, problem: () => null));
    try {
      await accounts.authorizeCalendar(account);
    } on Object {
      if (ref.mounted) state = AsyncData(before);
      rethrow;
    }
    await settings.setString(GoogleCalendarKeys.enabled, 'true');
    if (!ref.mounted) return;
    state = AsyncData(before.copyWith(enabled: true, problem: () => null));
    await refresh();
  }

  /// Desliga e apaga os eventos guardados neste aparelho.
  Future<void> disable() async {
    final settings = ref.read(settingsRepositoryProvider);
    final cache = ref.read(googleCalendarCacheProvider);
    await settings.setString(GoogleCalendarKeys.enabled, 'false');
    _wanted.clear();
    final s = await future;
    state = AsyncData(
      GoogleCalendarState(accountId: s.accountId, choices: s.choices),
    );
    await cache.clear();
  }

  Future<void> show(GoogleCalendarInfo calendar, {required bool on}) async {
    final settings = ref.read(settingsRepositoryProvider);
    final s = await future;
    final choices = {...s.choices, calendar.id: on};
    state = AsyncData(s.copyWith(choices: choices));
    await settings.setString(GoogleCalendarKeys.visible, jsonEncode(choices));
    // As desligadas não são buscadas: ao ligar, vai atrás delas.
    if (on) await refresh();
  }

  /// Busca de novo os anos já abertos (e o atual).
  Future<void> refresh() async {
    final s = await future;
    if (!s.enabled) return;
    _failedAt = null;
    _wanted.addAll({_now.year, ...s.years.keys});
    await _drain();
  }

  /// Garante `[from, to)`: busca o que falta e o que já está velho.
  Future<void> ensure(DateTime from, DateTime to) async {
    final s = state.value;
    if (s == null || !s.enabled) return;
    final now = _now;
    if (_failedAt case final failed?
        when now.difference(failed) < _retryAfter) {
      return;
    }
    for (var year = from.year; year <= to.year; year++) {
      if (year == to.year && !to.isAfter(DateTime(year))) break;
      final fetched = s.years[year]?.fetchedAt;
      final limit = (year - now.year).abs() <= 1 ? _freshFor : _farFreshFor;
      if (fetched == null || now.difference(fetched) >= limit) {
        _wanted.add(year);
      }
    }
    if (_wanted.isNotEmpty) await _drain();
  }

  /// O app voltou para a frente.
  Future<void> onResume() async {
    final now = _now;
    await ensure(now, addDays(now, 1));
  }

  Future<void> _drain() => _running ??= () async {
    try {
      // Algo pode ter sido pedido enquanto a busca terminava.
      do {
        await _fetchWanted();
      } while (_wanted.isNotEmpty &&
          ref.mounted &&
          (state.value?.enabled ?? false));
    } finally {
      _running = null;
    }
  }();

  Future<void> _fetchWanted() async {
    final api = ref.read(googleCalendarApiProvider);
    final cache = ref.read(googleCalendarCacheProvider);
    void update(GoogleCalendarState Function(GoogleCalendarState s) change) {
      final s = state.value;
      if (ref.mounted && s != null && s.enabled) state = AsyncData(change(s));
    }

    final account = state.value?.accountId;
    bool stillOn() =>
        ref.mounted &&
        (state.value?.enabled ?? false) &&
        state.value?.accountId == account;

    update((s) => s.copyWith(loading: true));
    try {
      final calendars = await api.calendars();
      if (!stillOn()) return;
      update((s) => s.copyWith(calendars: calendars));
      while (_wanted.isNotEmpty) {
        final year = _wanted.first;
        final shown = calendars.where(state.value!.shows).toList();
        final events = await Future.wait([
          for (final c in shown)
            api.events(c.id, DateTime(year), DateTime(year + 1)),
        ]);
        if (!stillOn()) return;
        // Uma agenda ligada no meio da busca: vale repetir este ano.
        final now = calendars.where(state.value!.shows).toList();
        if (now.any((c) => !shown.contains(c))) continue;
        _wanted.remove(year);
        update(
          (s) => s.copyWith(
            problem: () => null,
            years: {
              ...s.years,
              year: GoogleYear(
                fetchedAt: _now,
                events: [for (final list in events) ...list],
              ),
            },
          ),
        );
      }
      final s = state.value!;
      await cache.write(
        GoogleCalendarData(
          accountId: account!,
          calendars: s.calendars,
          years: s.years,
        ),
      );
      // Desligou enquanto gravava: o arquivo não pode ficar para trás.
      if (!stillOn()) await cache.clear();
    } on Object catch (e) {
      // Fica o que já estava guardado.
      _wanted.clear();
      if (!ref.mounted) return;
      _failedAt = _now;
      final problem = e is GoogleCalendarException
          ? e.problem
          : GoogleCalendarProblem.other;
      update((s) => s.copyWith(problem: () => problem));
    } finally {
      update((s) => s.copyWith(loading: false));
    }
  }
}

/// Como o evento [seriesId] se repete (só para a folha de importar).
final googleSeriesProvider = FutureProvider.autoDispose
    .family<GoogleSeries, ({String calendarId, String seriesId})>(
      (ref, key) => ref
          .watch(googleCalendarApiProvider)
          .series(key.calendarId, key.seriesId),
      retry: (_, _) => null,
    );

typedef BusySlot = ({String title, DateTime start, DateTime end});

/// O que já existe nesse horário, do Google e do app, para avisar ao escolher
/// a hora de uma tarefa (`taskId`: a que está sendo editada; `eventKey`: o
/// evento que está sendo importado). Vazio com o Google Agenda desligado.
final googleBusyProvider = Provider.autoDispose
    .family<
      List<BusySlot>,
      ({DateTime start, DateTime end, String? taskId, String? eventKey})
    >((ref, slot) {
      final on = ref.watch(
        googleCalendarProvider.select((s) => s.value?.enabled ?? false),
      );
      if (!on) return const [];
      final day = startOfDay(slot.start);
      final range = (from: day, to: addDays(day, 1));
      final entries = ref.watch(calendarEntriesProvider(range)).value;
      return [
        for (final e in eventsInTheWay(
          ref.watch(googleEventsProvider(range)),
          slot.start,
          slot.end,
        ))
          if (slot.eventKey == null ||
              slot.eventKey != e.id && slot.eventKey != e.seriesId)
            (title: e.title, start: e.start, end: e.end),
        for (final e in entries ?? const <CalendarEntry>[])
          // Só o que tem começo e fim; um lembrete solto não ocupa a hora.
          if (!e.allDay &&
              !e.done &&
              !e.missed &&
              e.task.id != slot.taskId &&
              e.task.startAt != null &&
              e.task.dueAt != null &&
              e.start.isBefore(slot.end) &&
              e.end.isAfter(slot.start))
            (title: e.task.title, start: e.start, end: e.end),
      ]..sort((a, b) => a.start.compareTo(b.start));
    });

/// Eventos já importados: a partir de que dia somem da agenda. Se a tarefa
/// foi excluída, o evento volta a aparecer.
final googleImportsProvider = Provider.autoDispose<Map<String, DateTime>>((
  ref,
) {
  final links = ref.watch(_importLinksProvider).value ?? const {};
  if (links.isEmpty) return const {};
  // Ainda carregando as tarefas: esconde, para o evento não piscar.
  final list = ref.watch(allTasksProvider).value;
  final tasks = list == null ? null : {for (final t in list) t.id};
  final result = <String, DateTime>{};
  for (final MapEntry(:key, :value) in links.entries) {
    final parts = value.split('|');
    if (parts.length != 2) continue;
    if (tasks != null && !tasks.contains(parts[0])) continue;
    if (DateTime.tryParse(parts[1]) case final from?) {
      result[key.substring(GoogleCalendarKeys.importPrefix.length)] = from;
    }
  }
  return result;
});

final _importLinksProvider = StreamProvider.autoDispose<Map<String, String>>(
  (ref) => ref
      .watch(settingsRepositoryProvider)
      .watchPrefix(GoogleCalendarKeys.importPrefix),
);

/// Valor guardado de uma importação.
String importLinkValue(String taskId, DateTime from) =>
    '$taskId|${from.year.toString().padLeft(4, '0')}-${two(from.month)}'
    '-${two(from.day)}';

/// Eventos do Google visíveis em `[from, to)`, em ordem; pede a busca do que
/// faltar.
final googleEventsProvider = Provider.autoDispose
    .family<List<GoogleEvent>, DateRange>((ref, r) {
      final s = ref.watch(googleCalendarProvider).value;
      if (s == null || !s.enabled) return const [];
      final controller = ref.read(googleCalendarProvider.notifier);
      unawaited(
        Future.microtask(() async {
          if (ref.mounted) await controller.ensure(r.from, r.to);
        }),
      );
      final imports = ref.watch(googleImportsProvider);
      final shown = {
        for (final c in s.calendars)
          if (s.shows(c)) c.id,
      };
      bool imported(GoogleEvent e) => [e.id, ?e.seriesId].any((key) {
        final from = imports[key];
        return from != null && !startOfDay(e.start).isBefore(from);
      });
      // O mesmo evento vem em dois anos (réveillon) ou em duas agendas.
      final byId = <String, GoogleEvent>{};
      for (var year = r.from.year; year <= r.to.year; year++) {
        for (final e in s.years[year]?.events ?? const <GoogleEvent>[]) {
          if (shown.contains(e.calendarId) &&
              e.touches(r.from, r.to) &&
              !imported(e)) {
            byId.putIfAbsent(e.id, () => e);
          }
        }
      }
      return byId.values.toList()..sort((a, b) {
        final byStart = a.start.compareTo(b.start);
        return byStart != 0 ? byStart : a.title.compareTo(b.title);
      });
    });
