import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/user_model.dart';

class TeacherResultsEntryScreen extends StatelessWidget {
  const TeacherResultsEntryScreen({
    super.key,
    required this.course,
    required this.students,
  });

  final CourseModel course;
  final List<UserModel> students;

  @override
  Widget build(BuildContext context) {
    final teacher = context.watch<UserModel>();

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: Text('${course.code} Results')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ResultEntryTable(
              course: course,
              students: students,
              actorUid: teacher.uid,
              isAdmin: false,
            ),
          ),
        ),
      ),
    );
  }
}
