/// Utilitários de data puros (sem Flutter), com suporte a `pt`, `en` e `es`.
library;

DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

/// Soma dias no calendário local preservando a hora do relógio.
DateTime addDays(DateTime d, int days) => DateTime(
  d.year,
  d.month,
  d.day + days,
  d.hour,
  d.minute,
  d.second,
  d.millisecond,
);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

const weekdayShort = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
const _weekdayShortEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _weekdayShortEs = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];

List<String> weekdaysShortFor(String lang) => switch (lang) {
  'en' => _weekdayShortEn,
  'es' => _weekdayShortEs,
  _ => weekdayShort,
};

const monthShort = [
  'jan',
  'fev',
  'mar',
  'abr',
  'mai',
  'jun',
  'jul',
  'ago',
  'set',
  'out',
  'nov',
  'dez',
];
const _monthShortEn = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const _monthShortEs = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

List<String> monthsShortFor(String lang) => switch (lang) {
  'en' => _monthShortEn,
  'es' => _monthShortEs,
  _ => monthShort,
};

const _monthNamesPt = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];
const _monthNamesEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _monthNamesEs = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

List<String> monthNamesFor(String lang) => switch (lang) {
  'en' => _monthNamesEn,
  'es' => _monthNamesEs,
  _ => _monthNamesPt,
};

const _weekdayNames = {
  'pt': ['Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'],
  'en': [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ],
  'es': [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ],
};

/// "Sexta", "Friday", "Viernes".
String weekdayName(DateTime d, {String lang = 'pt'}) =>
    (_weekdayNames[lang] ?? _weekdayNames['pt']!)[d.weekday - 1];

/// "18 de dezembro" / "December 18".
String formatDayMonth(DateTime d, {String lang = 'pt'}) {
  final month = monthNamesFor(lang)[d.month - 1];
  return lang == 'en' ? '$month ${d.day}' : '${d.day} de $month';
}

/// Dia curto para o fim da linha: "hoje", "ontem", "seg" (próximos 6 dias) ou
/// "30 dez".
String formatShortDay(DateTime d, DateTime now, {String lang = 'pt'}) {
  final days = DateTime.utc(
    d.year,
    d.month,
    d.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  if (days.abs() <= 1) return formatRelative(d, now, lang: lang).toLowerCase();
  if (days > 1 && days < 7) return weekdaysShortFor(lang)[d.weekday - 1];
  final month = monthsShortFor(lang)[d.month - 1];
  final base = lang == 'en' ? '$month ${d.day}' : '${d.day} $month';
  return d.year == now.year ? base : '$base ${d.year}';
}

String two(int n) => n.toString().padLeft(2, '0');

/// "14:05".
String formatTime(DateTime d) => '${two(d.hour)}:${two(d.minute)}';

/// "09:00 – 10:00".
String formatTimeRange(DateTime start, DateTime end) =>
    '${formatTime(start)} – ${formatTime(end)}';

/// "seg, 24 nov" / "Mon, Nov 24" / "lun, 24 nov" (com o ano só se diferente).
String formatDate(DateTime d, DateTime now, {String lang = 'pt'}) {
  final wd = weekdaysShortFor(lang)[d.weekday - 1];
  final m = monthsShortFor(lang)[d.month - 1];
  final base = lang == 'en' ? '$wd, $m ${d.day}' : '$wd, ${d.day} $m';
  return d.year == now.year ? base : '$base ${d.year}';
}

/// Rótulo relativo: "Hoje", "Amanhã", "Ontem" (ou equivalente em `en`/`es`) ou
/// a data, com a hora se [withTime].
String formatRelative(
  DateTime d,
  DateTime now, {
  bool withTime = false,
  String lang = 'pt',
}) {
  final days = startOfDay(d).difference(startOfDay(now)).inDays;
  final label = switch ((days, lang)) {
    (0, 'en') => 'Today',
    (1, 'en') => 'Tomorrow',
    (-1, 'en') => 'Yesterday',
    (0, 'es') => 'Hoy',
    (1, 'es') => 'Mañana',
    (-1, 'es') => 'Ayer',
    (0, _) => 'Hoje',
    (1, _) => 'Amanhã',
    (-1, _) => 'Ontem',
    _ => formatDate(d, now, lang: lang),
  };
  return withTime ? '$label, ${formatTime(d)}' : label;
}

/// Rótulo de agenda de uma tarefa: quando tem hora marcada e tanto [startAt]
/// quanto [dueAt] estão preenchidos com horários distintos, exibe o intervalo
/// (`Hoje, 09:00 – 10:00` no mesmo dia, ou `Hoje, 09:00 – Amanhã, 18:00` em
/// dias diferentes). Nos demais casos cai em [formatRelative].
String? formatTaskSchedule({
  required DateTime? startAt,
  required DateTime? dueAt,
  required bool hasTime,
  required DateTime today,
  String lang = 'pt',
}) {
  if (dueAt == null && startAt == null) return null;
  if (!hasTime) {
    return formatRelative(dueAt ?? startAt!, today, lang: lang);
  }
  if (startAt != null && dueAt != null && !startAt.isAtSameMomentAs(dueAt)) {
    if (isSameDay(startAt, dueAt)) {
      final day = formatRelative(dueAt, today, lang: lang);
      return '$day, ${formatTimeRange(startAt, dueAt)}';
    }
    final startLabel = formatRelative(
      startAt,
      today,
      withTime: true,
      lang: lang,
    );
    final dueLabel = formatRelative(dueAt, today, withTime: true, lang: lang);
    return '$startLabel – $dueLabel';
  }
  return formatRelative(dueAt ?? startAt!, today, withTime: true, lang: lang);
}
