import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../tasks/alarms.dart';

final _allDayHourProvider = StreamProvider.autoDispose<String?>(
  (ref) =>
      ref.watch(settingsRepositoryProvider).watchString(allDayReminderHourKey),
);

/// Hora em que as tarefas sem horário lembram.
final allDayHourProvider = Provider.autoDispose<int>(
  (ref) => parseAllDayHour(ref.watch(_allDayHourProvider).value),
);
