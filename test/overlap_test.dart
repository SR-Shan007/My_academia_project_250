import 'package:flutter_test/flutter_test.dart';
import 'package:university_cms/core/overlap.dart';

void main() {
  group('Time parsing and overlap', () {
    test('parseMinutes validates HH:mm strings', () {
      expect(OverlapChecker.parseMinutes('09:30'), 570);
      expect(OverlapChecker.parseMinutes('00:00'), 0);
      expect(OverlapChecker.parseMinutes('23:59'), 1439);
      expect(OverlapChecker.parseMinutes('24:00'), isNull);
      expect(OverlapChecker.parseMinutes('bad'), isNull);
    });

    test('isValidRange requires end strictly after start', () {
      expect(OverlapChecker.isValidRange('09:00', '10:30'), isTrue);
      expect(OverlapChecker.isValidRange('10:00', '10:00'), isFalse);
      expect(OverlapChecker.isValidRange('11:00', '10:00'), isFalse);
    });

    test('timesOverlap detects overlaps and allows back-to-back slots', () {
      expect(
        OverlapChecker.timesOverlap('09:00', '10:30', '10:00', '11:30'),
        isTrue,
      );
      expect(
        OverlapChecker.timesOverlap('09:00', '10:30', '10:30', '12:00'),
        isFalse,
      );
    });
  });

  group('Routine conflict detection', () {
    final existing = [
      const TimeSlot(
        id: 'r1',
        label: 'CSE101',
        dayOfWeek: DateTime.monday,
        startTime: '09:00',
        endTime: '10:30',
        teacherId: 't1',
        room: '301',
        batch: '2023',
      ),
    ];

    test('detects teacher, room, and batch (student group) conflicts', () {
      final conflicts = OverlapChecker.detectRoutineConflicts(
        candidate: const TimeSlot(
          id: 'r2',
          label: 'CSE102',
          dayOfWeek: DateTime.monday,
          startTime: '10:00',
          endTime: '11:30',
          teacherId: 't1',
          room: '301',
          batch: '2023',
        ),
        existing: existing,
      );

      final kinds = conflicts.map((c) => c.kind).toSet();
      expect(kinds, containsAll(['teacher', 'room', 'batch']));
    });

    test('ignores self when editing an existing slot', () {
      final conflicts = OverlapChecker.detectRoutineConflicts(
        candidate: existing.first,
        existing: existing,
      );
      expect(conflicts, isEmpty);
    });

    test('allows different days without conflict', () {
      final conflicts = OverlapChecker.detectRoutineConflicts(
        candidate: const TimeSlot(
          id: 'r3',
          label: 'CSE103',
          dayOfWeek: DateTime.tuesday,
          startTime: '09:00',
          endTime: '10:30',
          teacherId: 't1',
          room: '301',
          batch: '2023',
        ),
        existing: existing,
      );
      expect(conflicts, isEmpty);
    });
  });

  group('Exam room conflict detection', () {
    test('detects overlapping room usage on the same date', () {
      final examDate = DateTime(2026, 5, 10);
      final conflicts = OverlapChecker.detectRoomConflicts(
        candidate: TimeSlot(
          id: 'e2',
          label: 'SWE202',
          date: examDate,
          startTime: '11:00',
          endTime: '13:00',
          room: 'Hall-A',
        ),
        existing: [
          TimeSlot(
            id: 'e1',
            label: 'SWE201',
            date: examDate,
            startTime: '10:00',
            endTime: '12:00',
            room: 'hall-a',
          ),
        ],
      );

      expect(conflicts.length, 1);
      expect(conflicts.first.kind, 'room');
    });
  });
}
