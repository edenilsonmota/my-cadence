/// Lógica pura do histórico completo de rotinas (sem Flutter).
library;

import '../../core/dates.dart';
import '../../data/db/database.dart';
import '../../data/db/enums.dart';

/// Filtro de status da tela de histórico da rotina.
enum RoutineHistoryFilter { all, done, missed }

/// Resumo agregado do histórico de uma rotina.
class RoutineHistorySummary {
  const RoutineHistorySummary({required this.done, required this.missed});

  final int done;
  final int missed;

  int get total => done + missed;

  int get ratePercent => total == 0 ? 0 : ((done * 100) / total).round();
}

/// Conta ocorrências concluídas e não concluídas.
RoutineHistorySummary summarizeRoutineHistory(
  Iterable<TaskCompletion> completions,
) {
  var done = 0;
  var missed = 0;
  for (final c in completions) {
    if (c.status == OccurrenceStatus.concluida) {
      done++;
    } else {
      missed++;
    }
  }
  return RoutineHistorySummary(done: done, missed: missed);
}

/// Filtra e ordena (mais recente primeiro) as ocorrências de uma rotina por
/// status, data exata ([pickedDay]) e busca textual ([query]).
List<TaskCompletion> filterRoutineHistory(
  Iterable<TaskCompletion> completions, {
  RoutineHistoryFilter filter = RoutineHistoryFilter.all,
  String query = '',
  DateTime? pickedDay,
  required DateTime today,
  String lang = 'pt',
}) {
  final tokens = _normalize(query)
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList();

  final out = <TaskCompletion>[];
  for (final c in completions) {
    final matchesStatus = switch (filter) {
      RoutineHistoryFilter.all => true,
      RoutineHistoryFilter.done => c.status == OccurrenceStatus.concluida,
      RoutineHistoryFilter.missed => c.status == OccurrenceStatus.naoConcluida,
    };
    if (!matchesStatus) continue;
    if (pickedDay != null && !isSameDay(c.occurrence, pickedDay)) continue;
    if (tokens.isNotEmpty) {
      final hay = _searchableDay(c.occurrence, today: today, lang: lang);
      if (!tokens.every(hay.contains)) continue;
    }
    out.add(c);
  }
  out.sort((a, b) => b.occurrence.compareTo(a.occurrence));
  return out;
}

const _weekdayFullPt = [
  'segunda-feira',
  'terça-feira',
  'quarta-feira',
  'quinta-feira',
  'sexta-feira',
  'sábado',
  'domingo',
];
const _weekdayFullEn = [
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
];
const _weekdayFullEs = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

String _searchableDay(
  DateTime occ, {
  required DateTime today,
  required String lang,
}) {
  final wdFull = switch (lang) {
    'en' => _weekdayFullEn[occ.weekday - 1],
    'es' => _weekdayFullEs[occ.weekday - 1],
    _ => _weekdayFullPt[occ.weekday - 1],
  };
  final monthFull = monthNamesFor(lang)[occ.month - 1];
  final d2 = two(occ.day);
  final m2 = two(occ.month);
  final parts = [
    formatDate(occ, today, lang: lang),
    formatRelative(occ, today, lang: lang),
    wdFull,
    monthFull,
    '$d2/$m2/${occ.year}',
    '${occ.day}/${occ.month}/${occ.year}',
    '$m2/$d2/${occ.year}',
    '${occ.month}/${occ.day}/${occ.year}',
    '${occ.year}-$m2-$d2',
  ];
  return _normalize(parts.join(' '));
}

String _normalize(String s) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const to = 'aaaaaeeeeiiiiooooouuuucn';
  final lower = s.toLowerCase();
  final buf = StringBuffer();
  for (var i = 0; i < lower.length; i++) {
    final ch = lower[i];
    final idx = from.indexOf(ch);
    buf.write(idx >= 0 ? to[idx] : ch);
  }
  return buf.toString();
}
