import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/user_model.dart';

class TeacherResultsEntryScreen extends StatefulWidget {
  const TeacherResultsEntryScreen({
    super.key,
    required this.course,
    required this.students,
  });

  final CourseModel course;
  final List<UserModel> students;

  @override
  State<TeacherResultsEntryScreen> createState() =>
      _TeacherResultsEntryScreenState();
}

class _TeacherResultsEntryScreenState extends State<TeacherResultsEntryScreen> {
  bool _hasUnsavedChanges = false;

  Future<void> _confirmLeaveIfDirty() async {
    if (!_hasUnsavedChanges) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final leave = await ConfirmDialog.show(
      context,
      title: 'Unsaved Changes',
      message:
          'You have unsaved mark changes. Leave without saving?',
      confirmLabel: 'Leave',
      isDestructive: true,
    );
    if (leave && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final teacher = context.watch<UserModel>();

    return AppUtils.wrapMobilePreview(
      PopScope(
        canPop: !_hasUnsavedChanges,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmLeaveIfDirty();
        },
        child: Scaffold(
          appBar: AppBar(title: Text('${widget.course.code} Results')),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ResultEntryTable(
                course: widget.course,
                students: widget.students,
                actorUid: teacher.uid,
                isAdmin: false,
                onUnsavedChanged: (dirty) {
                  if (_hasUnsavedChanges != dirty) {
                    setState(() => _hasUnsavedChanges = dirty);
                  }
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
