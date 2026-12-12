import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/notice_model.dart';
import '../../models/semester_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/notice_service.dart';
import '../../services/semester_service.dart';

class AdminNoticesPage extends StatefulWidget {
  const AdminNoticesPage({super.key});

  @override
  State<AdminNoticesPage> createState() => _AdminNoticesPageState();
}

class _AdminNoticesPageState extends State<AdminNoticesPage> {
  final _noticeService = NoticeService();
  final _semesterService = SemesterService();
  final _courseService = CourseService();
  String? _categoryFilter;
  late final Stream<List<SemesterModel>> _semestersStream;
  late final Stream<List<CourseModel>> _coursesStream;
  late final Stream<List<NoticeModel>> _noticesStream;

  @override
  void initState() {
    super.initState();
    _semestersStream = _semesterService.watchAllSemesters();
    _coursesStream = _courseService.watchAllCourses();
    _noticesStream = _noticeService.watchAllNotices();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final admin = context.watch<UserModel>();

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: StreamBuilder<List<SemesterModel>>(
        stream: _semestersStream,
        builder: (context, semSnap) {
          final semesters = semSnap.data ?? const <SemesterModel>[];
          return StreamBuilder<List<CourseModel>>(
            stream: _coursesStream,
            builder: (context, courseSnap) {
              final courses = courseSnap.data ?? const <CourseModel>[];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Notices',
                              style: theme.textTheme.headlineSmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Publish announcements targeted to batches, semesters, courses, or everyone.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => _openNoticeDialog(
                          context,
                          semesters: semesters,
                          courses: courses,
                          actorId: admin.uid,
                        ),
                        icon: const Icon(Icons.campaign_outlined),
                        label: const Text('Publish Notice'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      CategoryChip(
                        label: 'All',
                        selected: _categoryFilter == null,
                        onTap: () => setState(() => _categoryFilter = null),
                      ),
                      ...NoticeCategories.all.map(
                        (cat) => CategoryChip(
                          label: NoticeCategories.label(cat),
                          selected: _categoryFilter == cat,
                          onTap: () => setState(() => _categoryFilter = cat),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Expanded(
                    child: StreamBuilder<List<NoticeModel>>(
                      stream: _noticesStream,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const LoadingView(
                            message: 'Loading notices...',
                          );
                        }
                        if (snapshot.hasError) {
                          return const ErrorState(
                            message: 'Could not load notices.',
                          );
                        }
                        final all = snapshot.data ?? const <NoticeModel>[];
                        final filtered = _categoryFilter == null
                            ? all
                            : all
                                .where((n) => n.category == _categoryFilter)
                                .toList();

                        if (filtered.isEmpty) {
                          return const EmptyState(
                            icon: Icons.campaign_outlined,
                            message: 'No notices published yet.',
                          );
                        }

                        return ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, i) {
                            final n = filtered[i];
                            return AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          n.title,
                                          style: theme.textTheme.titleMedium,
                                        ),
                                      ),
                                      StatusBadge(
                                        status: 'active',
                                        label:
                                            NoticeCategories.label(n.category),
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      StatusBadge(
                                        status: 'published',
                                        label:
                                            NoticeAudiences.label(n.audience),
                                      ),
                                      IconButton(
                                        tooltip: 'Edit notice',
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 20,
                                        ),
                                        onPressed: () => _openNoticeDialog(
                                          context,
                                          existing: n,
                                          semesters: semesters,
                                          courses: courses,
                                          actorId: admin.uid,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete notice',
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 20,
                                        ),
                                        onPressed: () async {
                                          final ok = await ConfirmDialog.show(
                                            context,
                                            title: 'Delete Notice',
                                            message: 'Delete "${n.title}"?',
                                            confirmLabel: 'Delete',
                                            isDestructive: true,
                                          );
                                          if (ok) {
                                            await _noticeService
                                                .deleteNotice(n.id);
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(n.body),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    AppUtils.formatDateTime(n.createdAt),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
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
        },
      ),
    );
  }

  Future<void> _openNoticeDialog(
    BuildContext context, {
    NoticeModel? existing,
    required List<SemesterModel> semesters,
    required List<CourseModel> courses,
    required String actorId,
  }) async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final bodyCtrl = TextEditingController(text: existing?.body ?? '');
    final batchCtrl = TextEditingController(text: existing?.batch ?? '');
    final deptCtrl = TextEditingController(text: existing?.department ?? '');
    var category = existing?.category ?? NoticeCategories.general;
    var audience = existing?.audience ?? NoticeAudiences.allStudents;
    String? semesterId = existing?.semesterId ??
        (semesters.isNotEmpty ? semesters.first.id : null);
    String? courseId =
        existing?.courseId ?? (courses.isNotEmpty ? courses.first.id : null);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Publish Notice' : 'Edit Notice'),
          content: SizedBox(
            width: 480,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'Title'),
                      validator: (v) => AppUtils.validateRequired(v, label: 'Title'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: bodyCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'Message'),
                      validator: (v) => AppUtils.validateRequired(v, label: 'Message'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: NoticeCategories.all
                          .map(
                            (c) => DropdownMenuItem<String>(
                              value: c,
                              child: Text(NoticeCategories.label(c)),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(
                        () => category = v ?? NoticeCategories.general,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      initialValue: audience,
                      decoration: const InputDecoration(labelText: 'Audience'),
                      items: NoticeAudiences.all
                          .map(
                            (a) => DropdownMenuItem<String>(
                              value: a,
                              child: Text(NoticeAudiences.label(a)),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(
                        () => audience = v ?? NoticeAudiences.allStudents,
                      ),
                    ),
                    if (audience == NoticeAudiences.batch) ...[
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: batchCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Target Batch (e.g. 2023)',
                        ),
                        validator: (v) =>
                            AppUtils.validateRequired(v, label: 'Batch'),
                      ),
                    ],
                    if (audience == NoticeAudiences.semester) ...[
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String?>(
                        initialValue: semesterId,
                        decoration:
                            const InputDecoration(labelText: 'Target Semester'),
                        items: semesters
                            .map(
                              (s) => DropdownMenuItem<String?>(
                                value: s.id,
                                child: Text(s.name),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => semesterId = v),
                      ),
                    ],
                    if (audience == NoticeAudiences.course) ...[
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String?>(
                        initialValue: courseId,
                        decoration:
                            const InputDecoration(labelText: 'Target Course'),
                        items: courses
                            .map(
                              (c) => DropdownMenuItem<String?>(
                                value: c.id,
                                child: Text('${c.code} — ${c.name}'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => courseId = v),
                      ),
                    ],
                    if (audience == NoticeAudiences.department) ...[
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: deptCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Target Department',
                        ),
                        validator: (v) =>
                            AppUtils.validateRequired(v, label: 'Department'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final model = NoticeModel(
                  id: existing?.id ?? '',
                  title: titleCtrl.text.trim(),
                  body: bodyCtrl.text.trim(),
                  category: category,
                  audience: audience,
                  batch: audience == NoticeAudiences.batch
                      ? batchCtrl.text.trim()
                      : null,
                  semesterId:
                      audience == NoticeAudiences.semester ? semesterId : null,
                  courseId:
                      audience == NoticeAudiences.course ? courseId : null,
                  department: audience == NoticeAudiences.department
                      ? deptCtrl.text.trim()
                      : null,
                  createdBy: existing?.createdBy ?? actorId,
                  createdAt: existing?.createdAt ?? DateTime.now(),
                );
                if (existing == null) {
                  await _noticeService.createNotice(model);
                } else {
                  await _noticeService.updateNotice(model);
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(existing == null ? 'Publish' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
