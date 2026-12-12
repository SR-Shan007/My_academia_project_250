import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../models/attendance_model.dart';
import '../../models/course_model.dart';
import '../../models/user_model.dart';

class AttendancePdf {
  AttendancePdf._();

  static Future<Uint8List> buildBytes({
    required CourseModel course,
    required List<UserModel> students,
    required List<AttendanceModel> sessions,
  }) async {
    final sortedSessions = List<AttendanceModel>.from(sessions)
      ..sort((a, b) => a.date.compareTo(b.date));

    final doc = pw.Document();

    final headers = <String>[
      'Student',
      'ID',
      ...sortedSessions.map(
        (s) => s.date.length >= 10 ? s.date.substring(5) : s.date,
      ),
      'Present',
    ];

    final rows = students.map((student) {
      var presentCount = 0;
      final marks = sortedSessions.map((session) {
        final mark = session.records[student.uid];
        if (mark == true) {
          presentCount++;
          return 'P';
        }
        if (mark == false) return 'A';
        return '-';
      }).toList();

      final total = sortedSessions.length;
      final pct = total == 0 ? 0 : ((presentCount / total) * 100).round();

      return <String>[
        student.name,
        student.studentId ?? '-',
        ...marks,
        '$presentCount/$total ($pct%)',
      ];
    }).toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => [
          pw.Text(
            '${course.code} — ${course.name}',
            style: const pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Attendance Report (${sortedSessions.length} classes, '
            '${students.length} students)',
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

    return doc.save();
  }

  static Future<void> download({
    required CourseModel course,
    required List<UserModel> students,
    required List<AttendanceModel> sessions,
  }) async {
    final bytes = await buildBytes(
      course: course,
      students: students,
      sessions: sessions,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: '${course.code}_attendance.pdf',
    );
  }

  static Future<void> printSheet({
    required CourseModel course,
    required List<UserModel> students,
    required List<AttendanceModel> sessions,
  }) async {
    final bytes = await buildBytes(
      course: course,
      students: students,
      sessions: sessions,
    );
    await Printing.layoutPdf(
      name: '${course.code}_attendance.pdf',
      onLayout: (_) async => bytes,
    );
  }
}
