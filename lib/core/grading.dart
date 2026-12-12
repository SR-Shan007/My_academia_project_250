class GradeOutcome {
  const GradeOutcome({
    required this.total,
    required this.grade,
    required this.gradePoint,
  });

  final double total;
  final String grade;
  final double gradePoint;
}

class GpaEntry {
  const GpaEntry({
    required this.gradePoint,
    required this.credit,
  });

  final double gradePoint;
  final double credit;
}

/// Pure grading, GPA, CGPA, and attendance percentage utilities.
class Grading {
  Grading._();

  // Assessment weights (must sum to 100).
  static const double assignmentWeight = 10;
  static const double classTestWeight = 20;
  static const double midtermWeight = 30;
  static const double finalExamWeight = 40;

  static double computeTotal({
    double? assignment,
    double? classTest,
    double? midterm,
    double? finalExam,
  }) {
    final sum = (assignment ?? 0) +
        (classTest ?? 0) +
        (midterm ?? 0) +
        (finalExam ?? 0);
    return double.parse(sum.toStringAsFixed(2));
  }

  static GradeOutcome evaluate({
    double? assignment,
    double? classTest,
    double? midterm,
    double? finalExam,
  }) {
    final total = computeTotal(
      assignment: assignment,
      classTest: classTest,
      midterm: midterm,
      finalExam: finalExam,
    );
    return fromTotal(total);
  }

  static GradeOutcome fromTotal(double total) {
    if (total >= 80) {
      return GradeOutcome(total: total, grade: 'A+', gradePoint: 4.00);
    }
    if (total >= 75) {
      return GradeOutcome(total: total, grade: 'A', gradePoint: 3.75);
    }
    if (total >= 70) {
      return GradeOutcome(total: total, grade: 'A-', gradePoint: 3.50);
    }
    if (total >= 65) {
      return GradeOutcome(total: total, grade: 'B+', gradePoint: 3.25);
    }
    if (total >= 60) {
      return GradeOutcome(total: total, grade: 'B', gradePoint: 3.00);
    }
    if (total >= 55) {
      return GradeOutcome(total: total, grade: 'B-', gradePoint: 2.75);
    }
    if (total >= 50) {
      return GradeOutcome(total: total, grade: 'C+', gradePoint: 2.50);
    }
    if (total >= 45) {
      return GradeOutcome(total: total, grade: 'C', gradePoint: 2.25);
    }
    if (total >= 40) {
      return GradeOutcome(total: total, grade: 'D', gradePoint: 2.00);
    }
    return GradeOutcome(total: total, grade: 'F', gradePoint: 0.00);
  }

  static double computeGpa(List<GpaEntry> entries) {
    double weightedSum = 0;
    double totalCredits = 0;
    for (final entry in entries) {
      if (entry.credit <= 0) continue;
      weightedSum += entry.gradePoint * entry.credit;
      totalCredits += entry.credit;
    }
    if (totalCredits <= 0) return 0.0;
    return double.parse((weightedSum / totalCredits).toStringAsFixed(2));
  }

  /// Attendance % = present / (present + absent) * 100.
  /// "leave" is excused and excluded from the denominator.
  static double attendancePercentage({
    required int present,
    required int absent,
  }) {
    final denominator = present + absent;
    if (denominator <= 0) return 0.0;
    return double.parse(((present / denominator) * 100).toStringAsFixed(1));
  }
}
