import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/batch_model.dart';
import '../../models/semester_model.dart';
import '../../models/user_model.dart';
import '../../services/batch_service.dart';
import '../../services/semester_service.dart';

class AdminBatchesPage extends StatefulWidget {
  const AdminBatchesPage({super.key});

  @override
  State<AdminBatchesPage> createState() => _AdminBatchesPageState();
}

class _AdminBatchesPageState extends State<AdminBatchesPage> {
  final _batchService = BatchService();
  final _semesterService = SemesterService();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final admin = context.watch<UserModel>();

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: StreamBuilder<List<SemesterModel>>(
        stream: _semesterService.watchAllSemesters(),
        builder: (context, semSnap) {
          final semesters = semSnap.data ?? const <SemesterModel>[];
          final semMap = {for (final s in semesters) s.id: s.name};

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Batches', style: theme.textTheme.headlineSmall),
                      Text(
                        'Changing a batch semester moves every student in that batch at once.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  FilledButton.icon(
                    onPressed: () => _openAddBatchDialog(
                      context,
                      semesters: semesters,
                      semMap: semMap,
                      actorId: admin.uid,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Batch'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: StreamBuilder<List<BatchModel>>(
                  stream: _batchService.watchAllBatches(),
                  builder: (context, batchSnap) {
                    if (batchSnap.connectionState == ConnectionState.waiting) {
                      return const LoadingView(message: 'Loading batches...');
                    }
                    if (batchSnap.hasError) {
                      return const ErrorState(
                        message: 'Could not load batches.',
                      );
                    }
                    final batches = batchSnap.data ?? const <BatchModel>[];
                    if (batches.isEmpty) {
                      return const EmptyState(
                        icon: Icons.groups_outlined,
                        message: 'No batches configured yet. Add one (e.g. 2023).',
                      );
                    }

                    return AppCard(
                      padding: EdgeInsets.zero,
                      child: ListView.separated(
                        itemCount: batches.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final b = batches[index];
                          final validSemId = semesters.any(
                            (s) => s.id == b.semesterId,
                          )
                              ? b.semesterId
                              : null;

                          return ListTile(
                            leading: CircleAvatar(
                              child: Text(
                                b.batch.length >= 2
                                    ? b.batch.substring(b.batch.length - 2)
                                    : b.batch,
                              ),
                            ),
                            title: Text('Batch ${b.batch}'),
                            subtitle: Text(
                              'Current semester: ${semMap[b.semesterId] ?? 'Unassigned'}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 220,
                                  child: DropdownButtonFormField<String?>(
                                    initialValue: validSemId,
                                    decoration: const InputDecoration(
                                      labelText: 'Current Semester',
                                      isDense: true,
                                    ),
                                    items: [
                                      const DropdownMenuItem<String?>(
                                        value: null,
                                        child: Text('Unassigned'),
                                      ),
                                      ...semesters.map(
                                        (s) => DropdownMenuItem<String?>(
                                          value: s.id,
                                          child: Text(s.name),
                                        ),
                                      ),
                                    ],
                                    onChanged: (nextSemId) async {
                                      await _batchService.saveBatch(
                                        batch: b.batch,
                                        semesterId: nextSemId ?? '',
                                        actorId: admin.uid,
                                        semesterName:
                                            semMap[nextSemId] ?? 'Unassigned',
                                      );
                                      if (context.mounted) {
                                        AppUtils.showSuccessSnackBar(
                                          context,
                                          'Batch ${b.batch} moved to ${semMap[nextSemId] ?? 'Unassigned'}.',
                                        );
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                IconButton(
                                  tooltip: 'Delete batch',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () async {
                                    final ok = await ConfirmDialog.show(
                                      context,
                                      title: 'Delete Batch',
                                      message: 'Delete batch ${b.batch}?',
                                      confirmLabel: 'Delete',
                                      isDestructive: true,
                                    );
                                    if (ok) {
                                      await _batchService.deleteBatch(
                                        b.batch,
                                        admin.uid,
                                      );
                                    }
                                  },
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

  Future<void> _openAddBatchDialog(
    BuildContext context, {
    required List<SemesterModel> semesters,
    required Map<String, String> semMap,
    required String actorId,
  }) async {
    final formKey = GlobalKey<FormState>();
    final batchCtrl = TextEditingController();
    String? semesterId = semesters.isNotEmpty ? semesters.first.id : null;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Batch'),
          content: SizedBox(
            width: 380,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: batchCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Batch (e.g. 2023)',
                    ),
                    validator: (v) {
                      final req = AppUtils.validateRequired(v, label: 'Batch');
                      if (req != null) return req;
                      if (!RegExp(r'^\d{4}$').hasMatch(v!.trim())) {
                        return 'Enter a 4-digit batch year (e.g. 2023)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String?>(
                    initialValue: semesterId,
                    decoration:
                        const InputDecoration(labelText: 'Current Semester'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Unassigned'),
                      ),
                      ...semesters.map(
                        (s) => DropdownMenuItem<String?>(
                          value: s.id,
                          child: Text(s.name),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => semesterId = v),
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
                await _batchService.saveBatch(
                  batch: batchCtrl.text.trim(),
                  semesterId: semesterId ?? '',
                  actorId: actorId,
                  semesterName: semMap[semesterId] ?? 'Unassigned',
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
