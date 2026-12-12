/// Pure time-slot and schedule conflict detection utilities.
class TimeSlot {
  const TimeSlot({
    required this.id,
    required this.label,
    required this.startTime,
    required this.endTime,
    this.dayOfWeek,
    this.date,
    this.teacherId = '',
    this.room = '',
    this.batch = '',
  });

  final String id;
  final String label;
  final String startTime; // "HH:mm"
  final String endTime; // "HH:mm"
  final int? dayOfWeek; // 1..7 for weekly recurring
  final DateTime? date; // one-off date
  final String teacherId;
  final String room;
  final String batch; // student group (e.g. "2023")
}

class ScheduleConflict {
  const ScheduleConflict({
    required this.kind,
    required this.message,
    required this.existingSlotId,
  });

  final String kind; // 'teacher' | 'room' | 'batch'
  final String message;
  final String existingSlotId;
}

class OverlapChecker {
  OverlapChecker._();

  /// Converts "HH:mm" into minutes since midnight, or null if invalid.
  static int? parseMinutes(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return h * 60 + m;
  }

  /// True when end time is strictly after start time.
  static bool isValidRange(String startTime, String endTime) {
    final start = parseMinutes(startTime);
    final end = parseMinutes(endTime);
    if (start == null || end == null) return false;
    return end > start;
  }

  /// Standard interval overlap: startA < endB && startB < endA.
  static bool timesOverlap(
    String startA,
    String endA,
    String startB,
    String endB,
  ) {
    final sA = parseMinutes(startA);
    final eA = parseMinutes(endA);
    final sB = parseMinutes(startB);
    final eB = parseMinutes(endB);
    if (sA == null || eA == null || sB == null || eB == null) return false;
    return sA < eB && sB < eA;
  }

  /// True if two slots fall on the same day/date.
  static bool sameDayOrDate(TimeSlot a, TimeSlot b) {
    if (a.date != null && b.date != null) {
      return a.date!.year == b.date!.year &&
          a.date!.month == b.date!.month &&
          a.date!.day == b.date!.day;
    }
    if (a.dayOfWeek != null && b.dayOfWeek != null) {
      return a.dayOfWeek == b.dayOfWeek;
    }
    if (a.date != null && b.dayOfWeek != null) {
      return a.date!.weekday == b.dayOfWeek;
    }
    if (b.date != null && a.dayOfWeek != null) {
      return b.date!.weekday == a.dayOfWeek;
    }
    return false;
  }

  /// Detects teacher, room, and batch (student group) conflicts against existing routine slots.
  static List<ScheduleConflict> detectRoutineConflicts({
    required TimeSlot candidate,
    required List<TimeSlot> existing,
  }) {
    final conflicts = <ScheduleConflict>[];
    final candRoom = candidate.room.trim().toLowerCase();
    final candBatch = candidate.batch.trim();

    for (final other in existing) {
      if (candidate.id.isNotEmpty && other.id == candidate.id) continue;
      if (!sameDayOrDate(candidate, other)) continue;
      if (!timesOverlap(
        candidate.startTime,
        candidate.endTime,
        other.startTime,
        other.endTime,
      )) {
        continue;
      }

      if (candidate.teacherId.isNotEmpty &&
          candidate.teacherId == other.teacherId) {
        conflicts.add(
          ScheduleConflict(
            kind: 'teacher',
            existingSlotId: other.id,
            message:
                'Teacher conflict with ${other.label} (${other.startTime}-${other.endTime}).',
          ),
        );
      }

      if (candRoom.isNotEmpty &&
          candRoom == other.room.trim().toLowerCase()) {
        conflicts.add(
          ScheduleConflict(
            kind: 'room',
            existingSlotId: other.id,
            message:
                'Room ${candidate.room} conflict with ${other.label} (${other.startTime}-${other.endTime}).',
          ),
        );
      }

      if (candBatch.isNotEmpty && candBatch == other.batch.trim()) {
        conflicts.add(
          ScheduleConflict(
            kind: 'batch',
            existingSlotId: other.id,
            message:
                'Batch $candBatch conflict with ${other.label} (${other.startTime}-${other.endTime}).',
          ),
        );
      }
    }

    return conflicts;
  }

  /// Detects room conflicts for exams on the same date.
  static List<ScheduleConflict> detectRoomConflicts({
    required TimeSlot candidate,
    required List<TimeSlot> existing,
  }) {
    final conflicts = <ScheduleConflict>[];
    final candRoom = candidate.room.trim().toLowerCase();
    if (candRoom.isEmpty) return conflicts;

    for (final other in existing) {
      if (candidate.id.isNotEmpty && other.id == candidate.id) continue;
      if (!sameDayOrDate(candidate, other)) continue;
      if (!timesOverlap(
        candidate.startTime,
        candidate.endTime,
        other.startTime,
        other.endTime,
      )) {
        continue;
      }
      if (candRoom == other.room.trim().toLowerCase()) {
        conflicts.add(
          ScheduleConflict(
            kind: 'room',
            existingSlotId: other.id,
            message:
                'Room ${candidate.room} already scheduled for ${other.label} (${other.startTime}-${other.endTime}).',
          ),
        );
      }
    }
    return conflicts;
  }
}
