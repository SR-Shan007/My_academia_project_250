import 'package:flutter_test/flutter_test.dart';
import 'package:university_cms/core/routine_schedule.dart';
import 'package:university_cms/models/routine_model.dart';

RoutineModel _routine({
  required String id,
  int? dayOfWeek,
  DateTime? date,
  String startTime = '09:00',
  String endTime = '10:30',
}) {
  return RoutineModel(
    id: id,
    courseId: 'c1',
    teacherId: 't1',
    semesterId: 's1',
    dayOfWeek: dayOfWeek,
    date: date,
    startTime: startTime,
    endTime: endTime,
    room: '301',
    published: true,
    createdBy: 'admin1',
  );
}

void main() {
  group('buildRoutineOccurrences', () {
    test('builds weekly routine occurrences across 7-day window', () {
      // Wednesday, 2026-12-09 at 08:00
      final now = DateTime(2026, 12, 9, 8, 0);
      final weeklyWed = _routine(
        id: 'r1',
        dayOfWeek: DateTime.wednesday,
        startTime: '09:00',
        endTime: '10:30',
      );
      final weeklyFri = _routine(
        id: 'r2',
        dayOfWeek: DateTime.friday,
        startTime: '11:00',
        endTime: '12:30',
      );

      final result = buildRoutineOccurrences(
        routines: [weeklyFri, weeklyWed],
        now: now,
      );

      // Window: Wed Dec 9 .. Wed Dec 16 -> Wed Dec 9, Fri Dec 11, Wed Dec 16
      expect(result.length, 3);
      expect(result[0].date, DateTime(2026, 12, 9));
      expect(result[0].routine.id, 'r1');
      expect(result[1].date, DateTime(2026, 12, 11));
      expect(result[1].routine.id, 'r2');
      expect(result[2].date, DateTime(2026, 12, 16));
      expect(result[2].routine.id, 'r1');
    });

    test('includes one-off routine only when within next 7 days', () {
      final now = DateTime(2026, 12, 9, 8, 0);
      final inWindow = _routine(
        id: 'r_in',
        date: DateTime(2026, 12, 12),
        startTime: '14:00',
        endTime: '15:30',
      );
      final outOfWindow = _routine(
        id: 'r_out',
        date: DateTime(2026, 12, 17),
        startTime: '14:00',
        endTime: '15:30',
      );
      final yesterday = _routine(
        id: 'r_past',
        date: DateTime(2026, 12, 8),
        startTime: '14:00',
        endTime: '15:30',
      );

      final result = buildRoutineOccurrences(
        routines: [inWindow, outOfWindow, yesterday],
        now: now,
      );

      expect(result.length, 1);
      expect(result.first.routine.id, 'r_in');
      expect(result.first.date, DateTime(2026, 12, 12));
    });

    test('excludes class that already ended today', () {
      // Wednesday 11:00 AM
      final now = DateTime(2026, 12, 9, 11, 0);
      final ended = _routine(
        id: 'ended',
        date: DateTime(2026, 12, 9),
        startTime: '09:00',
        endTime: '10:30',
      );
      final ongoing = _routine(
        id: 'ongoing',
        date: DateTime(2026, 12, 9),
        startTime: '10:30',
        endTime: '12:00',
      );

      final result = buildRoutineOccurrences(
        routines: [ended, ongoing],
        now: now,
      );

      expect(result.length, 1);
      expect(result.first.routine.id, 'ongoing');
    });

    test('handles Sunday to Monday week boundary', () {
      // Sunday, 2026-12-13 at 10:00 AM
      final now = DateTime(2026, 12, 13, 10, 0);
      final sundayClass = _routine(
        id: 'sun',
        dayOfWeek: DateTime.sunday,
        startTime: '14:00',
        endTime: '15:30',
      );
      final mondayClass = _routine(
        id: 'mon',
        dayOfWeek: DateTime.monday,
        startTime: '09:00',
        endTime: '10:30',
      );

      final result = buildRoutineOccurrences(
        routines: [mondayClass, sundayClass],
        now: now,
      );

      // Sun Dec 13 (today, not ended), Mon Dec 14 (tomorrow), Sun Dec 20 (day +7)
      expect(result.length, 3);
      expect(result[0].date, DateTime(2026, 12, 13));
      expect(result[0].routine.id, 'sun');
      expect(result[1].date, DateTime(2026, 12, 14));
      expect(result[1].routine.id, 'mon');
      expect(result[2].date, DateTime(2026, 12, 20));
      expect(result[2].routine.id, 'sun');

      expect(
        formatOccurrenceDayHeader(result[1].date, now),
        'Tomorrow',
      );
    });
  });
}
