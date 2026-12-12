import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/material_model.dart';
import '../../models/user_model.dart';
import '../../services/material_service.dart';

class TeacherMaterialsScreen extends StatefulWidget {
  const TeacherMaterialsScreen({super.key, required this.course});

  final CourseModel course;

  @override
  State<TeacherMaterialsScreen> createState() => _TeacherMaterialsScreenState();
}

class _TeacherMaterialsScreenState extends State<TeacherMaterialsScreen> {
  final _service = MaterialService();
  int _retrySeed = 0;

  Future<void> _showDialog(UserModel teacher, {MaterialModel? existing}) async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final urlCtrl = TextEditingController(text: existing?.url ?? '');
    var type = existing?.type ?? MaterialTypes.slide;
    var isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Material' : 'Edit Material'),
          content: SizedBox(
            width: 380,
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
                    onChanged: (v) {
                      if (v != null) setDialogState(() => type = v);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: urlCtrl,
                    decoration: const InputDecoration(labelText: 'Link URL'),
                    validator: (v) => AppUtils.validateUrl(v, label: 'URL'),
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
              label: existing == null ? 'Add' : 'Save',
              isLoading: isSaving,
              expand: false,
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                setDialogState(() => isSaving = true);
                try {
                  final model = MaterialModel(
                    id: existing?.id ?? '',
                    courseId: widget.course.id,
                    type: type,
                    title: titleCtrl.text.trim(),
                    url: urlCtrl.text.trim(),
                    addedBy: existing?.addedBy ?? teacher.uid,
                    createdAt: existing?.createdAt ?? DateTime.now(),
                  );
                  if (existing == null) {
                    await _service.addMaterial(
                      model,
                      courseCode: widget.course.code,
                    );
                  } else {
                    await _service.updateMaterial(model);
                  }
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                } catch (_) {
                  if (mounted) {
                    AppUtils.showErrorSnackBar(
                      this.context,
                      'Failed to save material.',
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
    urlCtrl.dispose();
  }

  Future<void> _delete(MaterialModel m) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Delete Material',
      message: 'Delete "${m.title}"?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok) return;
    try {
      await _service.deleteMaterial(m.id);
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Failed to delete material.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final teacher = context.watch<UserModel>();

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: Text('${widget.course.code} Materials')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showDialog(teacher),
          icon: const Icon(Icons.add),
          label: const Text('Add Material'),
        ),
        body: SafeArea(
          child: StreamBuilder<List<MaterialModel>>(
            key: ValueKey(_retrySeed),
            stream: _service.watchCourseMaterials(widget.course.id),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const LoadingView();
              }
              if (snap.hasError) {
                return ErrorState(
                  message: 'Could not load materials.',
                  retry: () => setState(() => _retrySeed++),
                );
              }
              final items = snap.data ?? const <MaterialModel>[];
              if (items.isEmpty) {
                return const EmptyState(
                  icon: Icons.folder_open_outlined,
                  message: 'No materials added yet.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  88,
                ),
                itemCount: items.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final m = items[index];
                  return AppCard(
                    onTap: () => AppUtils.openExternalUrl(context, m.url),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '${MaterialTypes.label(m.type)} • ${m.url}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _showDialog(teacher, existing: m),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(m),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
