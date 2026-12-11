import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/notice_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/notice_service.dart';

class AdminNoticesPage extends StatefulWidget {
  const AdminNoticesPage({super.key});

  @override
  State<AdminNoticesPage> createState() => _AdminNoticesPageState();
}

class _AdminNoticesPageState extends State<AdminNoticesPage> {
  final _noticeService = NoticeService();
  final _courseService = CourseService();
  int _retrySeed = 0;

  Future<void> _showCreateDialog(
    List<CourseModel> courses,
    String adminUid,
  ) async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    var selectedCourseId = '';
    var isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New Notice'),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (v) =>
                        AppUtils.validateRequired(v, label: 'Title'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCourseId,
                    decoration: const InputDecoration(labelText: 'Audience'),
                    items: [
                      const DropdownMenuItem<String>(
                        value: '',
                        child: Text('General (Everyone)'),
                      ),
                      ...courses.map(
                        (c) => DropdownMenuItem<String>(
                          value: c.id,
                          child: Text('${c.code} — ${c.name}'),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => selectedCourseId = value);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: bodyCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Notice body'),
                    validator: (v) =>
                        AppUtils.validateRequired(v, label: 'Notice body'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  isSaving ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            PrimaryButton(
              label: 'Publish',
              isLoading: isSaving,
              expand: false,
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                setDialogState(() => isSaving = true);
                try {
                  final notice = NoticeModel(
                    id: '',
                    title: titleCtrl.text.trim(),
                    body: bodyCtrl.text.trim(),
                    createdAt: DateTime.now(),
                    courseId: selectedCourseId.isEmpty ? null : selectedCourseId,
                    createdBy: adminUid,
                  );
                  await _noticeService.createNotice(notice);
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                  if (mounted) {
                    AppUtils.showSuccessSnackBar(
                      this.context,
                      'Notice published.',
                    );
                  }
                } catch (_) {
                  if (mounted) {
                    AppUtils.showErrorSnackBar(
                      this.context,
                      'Failed to publish notice.',
                    );
                  }
                } finally {
                  if (dialogContext.mounted) {
                    setDialogState(() => isSaving = false);
                  }
                }
              },
            ),
          ],
        ),
      ),
    );

    titleCtrl.dispose();
    bodyCtrl.dispose();
  }

  Future<void> _deleteNotice(NoticeModel notice) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Notice',
      message: 'Delete "${notice.title}"?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed) return;

    try {
      await _noticeService.deleteNotice(notice.id);
      if (mounted) AppUtils.showSuccessSnackBar(context, 'Notice deleted.');
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Could not delete notice.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<UserModel>();
    final theme = Theme.of(context);

    return StreamBuilder<List<CourseModel>>(
      key: ValueKey(_retrySeed),
      stream: _courseService.watchAllCourses(),
      builder: (context, courseSnap) {
        final courses = courseSnap.data ?? const <CourseModel>[];
        final coursesById = {for (final c in courses) c.id: c};

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: PrimaryButton(
                label: 'New Notice',
                icon: Icons.add,
                expand: false,
                onPressed: () => _showCreateDialog(courses, admin.uid),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: StreamBuilder<List<NoticeModel>>(
                stream: _noticeService.watchAllNotices(),
                builder: (context, noticeSnap) {
                  if (noticeSnap.connectionState == ConnectionState.waiting) {
                    return const LoadingView(message: 'Loading notices...');
                  }
                  if (noticeSnap.hasError) {
                    return ErrorState(
                      message: 'Could not load notices.',
                      retry: () => setState(() => _retrySeed++),
                    );
                  }

                  final notices = noticeSnap.data ?? const <NoticeModel>[];
                  if (notices.isEmpty) {
                    return const EmptyState(
                      icon: Icons.campaign_outlined,
                      message: 'No notices posted yet.',
                    );
                  }

                  return ListView.separated(
                    itemCount: notices.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final notice = notices[index];
                      final course = notice.courseId != null
                          ? coursesById[notice.courseId!]
                          : null;
                      final audience =
                          course != null ? course.code : 'General';

                      return AppCard(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    notice.title,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    '$audience • ${AppUtils.formatDate(notice.createdAt)}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    notice.body,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete notice',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _deleteNotice(notice),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
