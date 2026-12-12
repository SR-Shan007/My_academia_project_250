import 'package:flutter_test/flutter_test.dart';
import 'package:university_cms/core/grading.dart';

void main() {
  group('Grading weights and totals', () {
    test('weights sum to 100', () {
      const sum = Grading.assignmentWeight +
          Grading.classTestWeight +
          Grading.midtermWeight +
          Grading.finalExamWeight;
      expect(sum, 100);
    });

    test('computeTotal handles partial and full marks', () {
      expect(
        Grading.computeTotal(
          assignment: 8.5,
          classTest: 16,
          midterm: 25,
          finalExam: 32.5,
        ),
        82.0,
      );
      expect(Grading.computeTotal(assignment: 9, midterm: 21), 30.0);
      expect(Grading.computeTotal(), 0.0);
    });
  });

  group('Grading 4.00 scale boundaries', () {
    test('maps boundary totals to exact grades and grade points', () {
      expect(Grading.fromTotal(80).grade, 'A+');
      expect(Grading.fromTotal(80).gradePoint, 4.00);

      expect(Grading.fromTotal(79.99).grade, 'A');
      expect(Grading.fromTotal(75).gradePoint, 3.75);

      expect(Grading.fromTotal(70).grade, 'A-');
      expect(Grading.fromTotal(70).gradePoint, 3.50);

      expect(Grading.fromTotal(65).grade, 'B+');
      expect(Grading.fromTotal(60).grade, 'B');
      expect(Grading.fromTotal(55).grade, 'B-');
      expect(Grading.fromTotal(50).grade, 'C+');
      expect(Grading.fromTotal(45).grade, 'C');
      expect(Grading.fromTotal(40).grade, 'D');
      expect(Grading.fromTotal(40).gradePoint, 2.00);

      expect(Grading.fromTotal(39.99).grade, 'F');
      expect(Grading.fromTotal(39.99).gradePoint, 0.00);
    });
  });

  group('GPA and CGPA computation', () {
    test('computes credit-weighted GPA accurately', () {
      final gpa = Grading.computeGpa(const [
        GpaEntry(gradePoint: 4.00, credit: 3),
        GpaEntry(gradePoint: 3.50, credit: 3),
        GpaEntry(gradePoint: 3.00, credit: 1.5),
      ]);
      // (12 + 10.5 + 4.5) / 7.5 = 27 / 7.5 = 3.60
      expect(gpa, 3.60);
    });

    test('returns 0.0 for empty or zero-credit list', () {
      expect(Grading.computeGpa(const []), 0.0);
      expect(
        Grading.computeGpa(const [GpaEntry(gradePoint: 4.0, credit: 0)]),
        0.0,
      );
    });
  });

  group('Attendance percentage', () {
    test('excludes leave by using present / (present + absent)', () {
      expect(Grading.attendancePercentage(present: 8, absent: 2), 80.0);
      expect(Grading.attendancePercentage(present: 7, absent: 3), 70.0);
      expect(Grading.attendancePercentage(present: 0, absent: 0), 0.0);
    });
  });
}
