import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/batch_model.dart';
import '../../models/semester_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/batch_service.dart';
import '../../services/semester_service.dart';
import '../../services/user_service.dart';
import '../auth/change_password_screen.dart';
import 'results_screen.dart';

class StudentProfileTab extends StatefulWidget {
  const StudentProfileTab({super.key});

  @override
  State<StudentProfileTab> createState() => _StudentProfileTabState();
}

class _StudentProfileTabState extends State<StudentProfileTab> {
  final _formKey = GlobalKey<FormState>();
  final _semesterService = SemesterService();
  final _batchService = BatchService();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  bool _initialized = false;
  bool _isSaving = false;
  bool _isSigningOut = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile(UserModel user) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await context.read<UserService>().updateOwnProfile(
            uid: user.uid,
            name: _nameCtrl.text,
            phone: _phoneCtrl.text,
          );
      if (mounted) {
        AppUtils.showSuccessSnackBar(context, 'Profile updated.');
      }
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Could not update profile.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _signOut() async {
    setState(() => _isSigningOut = true);
    try {
      await context.read<AuthService>().signOut();
    } on AuthException catch (e) {
      if (mounted) AppUtils.showErrorSnackBar(context, e.message);
    } catch (_) {
      if (mounted) AppUtils.showErrorSnackBar(context, 'Failed to sign out.');
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);

    if (!_initialized) {
      _nameCtrl.text = user.name;
      _phoneCtrl.text = user.phone;
      _initialized = true;
    }

    return StreamBuilder<BatchModel?>(
      stream: _batchService.watchBatch(user.batch),
      builder: (context, batchSnap) {
        final batchSemesterId = batchSnap.data?.semesterId;

        return StreamBuilder<List<SemesterModel>>(
          stream: _semesterService.watchAllSemesters(),
          builder: (context, semSnap) {
            final semestersById = {
              for (final s in semSnap.data ?? const <SemesterModel>[]) s.id: s,
            };
            final semName =
                batchSemesterId != null && batchSemesterId.isNotEmpty
                    ? (semestersById[batchSemesterId]?.name ?? batchSemesterId)
                    : 'Unassigned';

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name, style: theme.textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.xs),
                      Text(user.email, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: AppSpacing.sm),
                      Text('Student ID: ${user.studentId ?? '-'}'),
                      Text('Batch: ${user.batch ?? '-'}'),
                      Text('Dept Code: ${user.deptCode ?? '-'}'),
                      Text('Roll: ${user.roll ?? '-'}'),
                      Text(
                        'Department: ${user.department.isEmpty ? '-' : user.department}',
                      ),
                      Text('Current Semester: $semName'),
                      const SizedBox(height: AppSpacing.md),
                      Chip(label: Text('Role: ${user.role}')),
                    ],
                  ),
                ),
                const SectionHeader(title: 'Edit Contact Info'),
                AppCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _nameCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Full name'),
                          validator: (v) => AppUtils.validateRequired(
                            v,
                            label: 'Full name',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration:
                              const InputDecoration(labelText: 'Phone'),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        PrimaryButton(
                          label: 'Save changes',
                          isLoading: _isSaving,
                          onPressed: () => _saveProfile(user),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const StudentResultsScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.grade_outlined),
                  label: const Text('My Results & CGPA'),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ChangePasswordScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.lock_reset_outlined),
                  label: const Text('Change password'),
                ),
                const SizedBox(height: AppSpacing.md),
                PrimaryButton(
                  label: 'Log out',
                  icon: Icons.logout,
                  isLoading: _isSigningOut,
                  onPressed: _signOut,
                ),
              ],
            );
          },
        );
      },
    );
  }
}
