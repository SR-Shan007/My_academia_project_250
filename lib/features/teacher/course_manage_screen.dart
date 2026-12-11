import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../services/course_service.dart';

class CourseManageScreen extends StatefulWidget {
  const CourseManageScreen({
    super.key,
    required this.course,
  });

  final CourseModel course;

  @override
  State<CourseManageScreen> createState() => _CourseManageScreenState();
}

class _CourseManageScreenState extends State<CourseManageScreen> {
  final _formKey = GlobalKey<FormState>();
  final _courseService = CourseService();
  late final TextEditingController _classroomController;
  late final TextEditingController _resultUrlController;
  late List<CourseMaterial> _materials;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _classroomController =
        TextEditingController(text: widget.course.classroomCode);
    _resultUrlController = TextEditingController(text: widget.course.resultUrl);
    _materials = List<CourseMaterial>.from(widget.course.materials);
  }

  @override
  void dispose() {
    _classroomController.dispose();
    _resultUrlController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await _courseService.updateTeacherCourseDetails(
        courseId: widget.course.id,
        classroomCode: _classroomController.text,
        resultUrl: _resultUrlController.text,
        materials: _materials,
      );
      if (mounted) {
        AppUtils.showSuccessSnackBar(context, 'Course details saved.');
      }
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Failed to save course changes.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _showMaterialDialog({int? editIndex}) async {
    final existing = editIndex != null ? _materials[editIndex] : null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final urlCtrl = TextEditingController(text: existing?.url ?? '');
    final dialogFormKey = GlobalKey<FormState>();
    var selectedType = existing?.type ?? MaterialTypes.book;

    final result = await showDialog<CourseMaterial>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Material' : 'Edit Material'),
          content: SizedBox(
            width: 380,
            child: Form(
              key: dialogFormKey,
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
                    initialValue: selectedType,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: MaterialTypes.all
                        .map(
                          (t) => DropdownMenuItem<String>(
                            value: t,
                            child: Text(MaterialTypes.label(t)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => selectedType = value);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: urlCtrl,
                    decoration: const InputDecoration(labelText: 'Link URL'),
                    validator: (v) => AppUtils.validateUrl(v, label: 'Link URL'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!dialogFormKey.currentState!.validate()) return;
                Navigator.of(dialogContext).pop(
                  CourseMaterial(
                    title: titleCtrl.text.trim(),
                    type: selectedType,
                    url: urlCtrl.text.trim(),
                  ),
                );
              },
              child: Text(existing == null ? 'Add' : 'Update'),
            ),
          ],
        ),
      ),
    );

    titleCtrl.dispose();
    urlCtrl.dispose();

    if (result != null) {
      setState(() {
        if (editIndex != null) {
          _materials[editIndex] = result;
        } else {
          _materials.add(result);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: Text(widget.course.code)),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text(widget.course.name, style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: _classroomController,
                  decoration: const InputDecoration(
                    labelText: 'Google Classroom code',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _resultUrlController,
                  decoration: const InputDecoration(
                    labelText: 'Result URL (optional)',
                  ),
                  validator: AppUtils.validateOptionalUrl,
                ),
                SectionHeader(
                  title: 'Materials (${_materials.length})',
                  trailing: TextButton.icon(
                    onPressed: () => _showMaterialDialog(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add'),
                  ),
                ),
                if (_materials.isEmpty)
                  const EmptyState(
                    icon: Icons.folder_open_outlined,
                    message: 'No materials yet. Tap Add to attach links.',
                  )
                else
                  ..._materials.asMap().entries.map((entry) {
                    final index = entry.key;
                    final material = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    material.title,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    '${MaterialTypes.label(material.type)} • ${material.url}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit',
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () =>
                                  _showMaterialDialog(editIndex: index),
                            ),
                            IconButton(
                              tooltip: 'Remove',
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () {
                                setState(() => _materials.removeAt(index));
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  label: 'Save changes',
                  icon: Icons.save_outlined,
                  isLoading: _isSaving,
                  onPressed: _saveChanges,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
