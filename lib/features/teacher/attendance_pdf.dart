import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/constants.dart';
import '../../core/grading.dart';
import '../../models/attendance_model.dart';
import '../../models/course_model.dart';
import '../../models/user_model.dart';

class AttendancePdf {
  AttendancePdf._();

  static Future<void> export({
    required CourseModel course,
    required List<UserModel> students,
    required List<AttendanceModel> sessions,
  }) async {
    final sortedSessions = List<AttendanceModel>.from(sessions)
      ..sort((a, b) => a.date.compareTo(b.date));
    final sortedStudents = List<UserModel>.from(students)
      ..sort(UserModel.compareByStudentId);

    final doc = pw.Document();

    final headers = <String>[
      'Student',
      'ID',
      ...sortedSessions.map(
        (s) => s.date.length >= 10 ? s.date.substring(5) : s.date,
      ),
      'P / A / L',
      '%',
    ];

    final rows = sortedStudents.map((student) {
      var present = 0;
      var absent = 0;
      var leave = 0;
      final marks = sortedSessions.map((session) {
        final status = session.records[student.uid];
        if (status == AttendanceStatus.present) {
          present++;
          return 'P';
        }
        if (status == AttendanceStatus.absent) {
          absent++;
          return 'A';
        }
        if (status == AttendanceStatus.leave) {
          leave++;
          return 'L';
        }
        return '-';
      }).toList();

      final pct = Grading.attendancePercentage(
        present: present,
        absent: absent,
      );

      return <String>[
        student.name,
        student.studentId ?? '-',
        ...marks,
        '$present/$absent/$leave',
        '${pct.toStringAsFixed(1)}%',
      ];
    }).toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => [
          pw.Text(
            '${course.code} — ${course.name}',
            style: const pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Attendance Report (${sortedSessions.length} classes, '
            '${students.length} students • Leave excluded from %)',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: rows,
            headerStyle: const pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.indigo50,
            ),
            cellAlignment: pw.Alignment.centerLeft,
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      name: '${course.code}_attendance.pdf',
      onLayout: (_) async => doc.save(),
    );
  }
}
