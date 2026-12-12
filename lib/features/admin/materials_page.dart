import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/material_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/material_service.dart';

class AdminMaterialsPage extends StatefulWidget {
  const AdminMaterialsPage({super.key});

  @override
  State<AdminMaterialsPage> createState() => _AdminMaterialsPageState();
}

class _AdminMaterialsPageState extends State<AdminMaterialsPage> {
  final _materialService = MaterialService();
  final _courseService = CourseService();
  final _searchCtrl = TextEditingController();
  String _query = '';
  String? _typeFilter;
  late final Stream<List<CourseModel>> _coursesStream;
  late final Stream<List<MaterialModel>> _materialsStream;

  @override
  void initState() {
    super.initState();
    _coursesStream = _courseService.watchAllCourses();
    _materialsStream = _materialService.watchAllMaterials();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final admin = context.watch<UserModel>();

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: StreamBuilder<List<CourseModel>>(
        stream: _coursesStream,
        builder: (context, courseSnap) {
          final courses = courseSnap.data ?? const <CourseModel>[];
          final courseMap = {for (final c in courses) c.id: c};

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
                          'Study Materials',
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Manage lecture slides, notes, and reference links across courses.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _openMaterialDialog(
                      context,
                      courses: courses,
                      courseMap: courseMap,
                      actorId: admin.uid,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Material'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 320,
                    child: SearchField(
                      controller: _searchCtrl,
                      hintText: 'Search materials by title or course...',
                      onChanged: (v) =>
                          setState(() => _query = v.trim().toLowerCase()),
                    ),
                  ),
                  CategoryChip(
                    label: 'All',
                    selected: _typeFilter == null,
                    onTap: () => setState(() => _typeFilter = null),
                  ),
                  ...MaterialTypes.all.map(
                    (t) => CategoryChip(
                      label: MaterialTypes.label(t),
                      selected: _typeFilter == t,
                      onTap: () => setState(() => _typeFilter = t),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: StreamBuilder<List<MaterialModel>>(
                  stream: _materialsStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const LoadingView(message: 'Loading materials...');
                    }
                    if (snapshot.hasError) {
                      return const ErrorState(
                        message: 'Could not load study materials.',
                      );
                    }
                    final all = snapshot.data ?? const <MaterialModel>[];
                    final filtered = all.where((m) {
                      if (_typeFilter != null && m.type != _typeFilter) {
                        return false;
                      }
                      if (_query.isEmpty) return true;
                      final code = courseMap[m.courseId]?.code ?? '';
                      return m.title.toLowerCase().contains(_query) ||
                          code.toLowerCase().contains(_query);
                    }).toList();

                    if (filtered.isEmpty) {
                      return const EmptyState(
                        icon: Icons.folder_open_outlined,
                        title: 'No study materials found',
                        message: 'Add a material or adjust your filters.',
                      );
                    }

                    return AppCard(
                      padding: EdgeInsets.zero,
                      child: ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final m = filtered[i];
                          final course = courseMap[m.courseId];
                          return ListTile(
                            leading: const Icon(Icons.link),
                            title: Text(m.title),
                            subtitle: Text(
                              '${course?.code ?? m.courseId} • ${MaterialTypes.label(m.type)} • ${AppUtils.formatShortDate(m.createdAt)}',
                            ),
                            trailing: PopupMenuButton<String>(
                              tooltip: 'Material actions',
                              icon: const Icon(Icons.more_vert, size: 20),
                              onSelected: (action) async {
                                switch (action) {
                                  case 'open':
                                    await AppUtils.openExternalUrl(
                                      context,
                                      m.url,
                                    );
                                    break;
                                  case 'edit':
                                    await _openMaterialDialog(
                                      context,
                                      existing: m,
                                      courses: courses,
                                      courseMap: courseMap,
                                      actorId: admin.uid,
                                    );
                                    break;
                                  case 'delete':
                                    final ok = await ConfirmDialog.show(
                                      context,
                                      title: 'Delete Material',
                                      message: 'Delete "${m.title}"?',
                                      confirmLabel: 'Delete',
                                      isDestructive: true,
                                    );
                                    if (ok) {
                                      await _materialService
                                          .deleteMaterial(m.id);
                                    }
                                    break;
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'open',
                                  child: Text('Open link'),
                                ),
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openMaterialDialog(
    BuildContext context, {
    MaterialModel? existing,
    required List<CourseModel> courses,
    required Map<String, CourseModel> courseMap,
    required String actorId,
  }) async {
    if (courses.isEmpty) {
      AppUtils.showErrorSnackBar(context, 'Create a course first.');
      return;
    }
    final formKey = GlobalKey<FormState>();
    var courseId = existing?.courseId ?? courses.first.id;
    var type = existing?.type ?? MaterialTypes.slide;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final urlCtrl = TextEditingController(text: existing?.url ?? '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add Material' : 'Edit Material'),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: courseId,
                    decoration: const InputDecoration(labelText: 'Course'),
                    items: courses
                        .map(
                          (c) => DropdownMenuItem<String>(
                            value: c.id,
                            child: Text('${c.code} — ${c.name}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setState(() => courseId = v ?? courses.first.id),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: MaterialTypes.all
                        .map(
                          (t) => DropdownMenuItem<String>(
                            value: t,
                            child: Text(MaterialTypes.label(t)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setState(() => type = v ?? MaterialTypes.slide),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (v) => AppUtils.validateRequired(v, label: 'Title'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: urlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'External URL (Drive, PDF, Classroom...)',
                    ),
                    validator: AppUtils.validateUrl,
                  ),
                ],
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
                final model = MaterialModel(
                  id: existing?.id ?? '',
                  courseId: courseId,
                  title: titleCtrl.text.trim(),
                  type: type,
                  url: urlCtrl.text.trim(),
                  addedBy: existing?.addedBy ?? actorId,
                  createdAt: existing?.createdAt ?? DateTime.now(),
                );
                if (existing == null) {
                  await _materialService.addMaterial(
                    model,
                    courseCode: courseMap[courseId]?.code ?? courseId,
                  );
                } else {
                  await _materialService.updateMaterial(model);
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(existing == null ? 'Add' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
