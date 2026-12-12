import 'package:flutter_test/flutter_test.dart';
import 'package:university_cms/core/constants.dart';
import 'package:university_cms/core/utils.dart';

void main() {
  group('SustEmailParser', () {
    test('parses valid 10-digit student email and normalizes case/whitespace', () {
      final info = SustEmailParser.parse('  2023831031@STUDENT.SUST.EDU  ');
      expect(info.normalizedEmail, '2023831031@student.sust.edu');
      expect(info.role, AppRoles.student);
      expect(info.studentId, '2023831031');
      expect(info.batch, '2023');
      expect(info.deptCode, '831');
      expect(info.roll, '31');
    });

    test('rejects student email without exactly 10 digits', () {
      expect(
        () => SustEmailParser.parse('202383103@student.sust.edu'),
        throwsFormatException,
      );
      expect(
        () => SustEmailParser.parse('abc1234567@student.sust.edu'),
        throwsFormatException,
      );
    });

    test('parses valid IICT teacher email', () {
      final info = SustEmailParser.parse('dr.rahman.iict@sust.edu');
      expect(info.normalizedEmail, 'dr.rahman.iict@sust.edu');
      expect(info.role, AppRoles.teacher);
      expect(info.studentId, isNull);
      expect(info.batch, isNull);
    });

    test('rejects non-SUST and other SUST emails', () {
      expect(
        () => SustEmailParser.parse('user@gmail.com'),
        throwsFormatException,
      );
      expect(
        () => SustEmailParser.parse('admin@sust.edu'),
        throwsFormatException,
      );
    });

    test('validateForSide matches selected side and prompts toggle switch on mismatch', () {
      expect(
        SustEmailParser.validateForSide(
          '2023831031@student.sust.edu',
          AppRoles.student,
        ),
        isNull,
      );
      expect(
        SustEmailParser.validateForSide(
          'name.iict@sust.edu',
          AppRoles.teacher,
        ),
        isNull,
      );
      expect(
        SustEmailParser.validateForSide(
          'name.iict@sust.edu',
          AppRoles.student,
        ),
        contains('Switch to Teacher'),
      );
      expect(
        SustEmailParser.validateForSide(
          '2023831031@student.sust.edu',
          AppRoles.teacher,
        ),
        contains('Switch to Student'),
      );
      expect(
        SustEmailParser.validateForSide(
          '12345@student.sust.edu',
          AppRoles.student,
        ),
        contains('10-digit'),
      );
    });

    // DEV ONLY - remove before release
    test('accepts devTeacherEmails as teacher in parse and validateForSide', () {
      final devEmail = devTeacherEmails.first;
      final info = SustEmailParser.parse(devEmail.toUpperCase());
      expect(info.role, AppRoles.teacher);
      expect(
        SustEmailParser.validateForSide(devEmail, AppRoles.teacher),
        isNull,
      );
      expect(
        SustEmailParser.validateForSide(devEmail, AppRoles.student),
        contains('Switch to Teacher'),
      );
    });
  });
}
