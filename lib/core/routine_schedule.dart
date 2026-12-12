import '../models/routine_model.dart';
import 'utils.dart';

class RoutineOccurrence {
  const RoutineOccurrence({
    required this.routine,
    required this.date,
    required this.startDateTime,
    required this.endDateTime,
  });

  final RoutineModel routine;
  final DateTime date;
  final DateTime startDateTime;
  final DateTime endDateTime;
}

(int, int) _parseHourMinute(String hhmm, {int fallbackHour = 9}) {
  final parts = hhmm.trim().split(':');
  if (parts.length != 2) return (fallbackHour, 0);
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
    return (fallbackHour, 0);
  }
  return (h, m);
}

bool _occursOnDay(RoutineModel r, DateTime day) {
  if (r.date != null) {
    return r.date!.year == day.year &&
        r.date!.month == day.month &&
        r.date!.day == day.day;
  }
  return r.dayOfWeek == day.weekday;
}

/// Builds concrete class occurrences from [routines] across the window
/// starting at [now]'s calendar day through [daysAhead] days after today.
///
/// - Weekly routines match `dayOfWeek` (Mon=1 .. Sun=7) against `DateTime.weekday`.
/// - One-off routines match `date` within `[today, today + daysAhead]`.
/// - For today (`offset == 0`), classes whose `endTime` is at or before [now]
///   are excluded.
/// - Results are sorted by date, then start time.
List<RoutineOccurrence> buildRoutineOccurrences({
  required List<RoutineModel> routines,
  required DateTime now,
  int daysAhead = 7,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final occurrences = <RoutineOccurrence>[];

  for (var offset = 0; offset <= daysAhead; offset++) {
    final day = DateTime(today.year, today.month, today.day + offset);
    for (final r in routines) {
      if (!_occursOnDay(r, day)) continue;

      final (startH, startM) = _parseHourMinute(r.startTime, fallbackHour: 9);
      final (endH, endM) = _parseHourMinute(r.endTime, fallbackHour: 10);
      final startDt = DateTime(day.year, day.month, day.day, startH, startM);
      final endDt = DateTime(day.year, day.month, day.day, endH, endM);

      if (offset == 0 && !endDt.isAfter(now)) {
        continue;
      }

      occurrences.add(
        RoutineOccurrence(
          routine: r,
          date: day,
          startDateTime: startDt,
          endDateTime: endDt,
        ),
      );
    }
  }

  occurrences.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
  return occurrences;
}

/// Formats a day header for upcoming classes ("Tomorrow" or e.g. "Wed, 14 Dec").
String formatOccurrenceDayHeader(DateTime day, DateTime now) {
  final normalizedDay = DateTime(day.year, day.month, day.day);
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  if (normalizedDay == tomorrow) return 'Tomorrow';
  return AppUtils.formatDayMonth(normalizedDay);
}
