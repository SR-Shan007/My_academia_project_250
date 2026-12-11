import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/user_model.dart';
import '../../services/user_service.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _updatingUid;
  int _retrySeed = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _changeRole(UserModel target, String newRole) async {
    if (target.role == newRole) return;

    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Change User Role',
      message: 'Change ${target.name} (${target.email}) '
          'from "${target.role}" to "$newRole"?',
      confirmLabel: 'Change role',
    );
    if (!confirmed || !mounted) return;

    setState(() => _updatingUid = target.uid);
    try {
      await context.read<UserService>().updateUserRole(
            uid: target.uid,
            role: newRole,
          );
      if (mounted) {
        AppUtils.showSuccessSnackBar(
          context,
          'Updated ${target.name} to $newRole.',
        );
      }
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Failed to update user role.');
      }
    } finally {
      if (mounted) setState(() => _updatingUid = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentAdmin = context.watch<UserModel>();
    final userService = context.read<UserService>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              labelText: 'Search by name or email',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Expanded(
          child: StreamBuilder<List<UserModel>>(
            key: ValueKey(_retrySeed),
            stream: userService.watchAllUsers(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingView(message: 'Loading users...');
              }
              if (snapshot.hasError) {
                return ErrorState(
                  message: 'Could not load users.',
                  retry: () => setState(() => _retrySeed++),
                );
              }

              final allUsers = snapshot.data ?? const <UserModel>[];
              final filtered = _query.isEmpty
                  ? allUsers
                  : allUsers
                      .where(
                        (u) =>
                            u.name.toLowerCase().contains(_query) ||
                            u.email.toLowerCase().contains(_query),
                      )
                      .toList();

              if (filtered.isEmpty) {
                return const EmptyState(
                  icon: Icons.people_outline,
                  message: 'No matching users found.',
                );
              }

              return AppCard(
                padding: EdgeInsets.zero,
                child: SingleChildScrollView(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Name')),
                        DataColumn(label: Text('Email')),
                        DataColumn(label: Text('ID / Dept')),
                        DataColumn(label: Text('Role')),
                      ],
                      rows: filtered.map((user) {
                        final isSelf = user.uid == currentAdmin.uid;
                        final isUpdating = _updatingUid == user.uid;
                        final meta = [
                          if (user.studentId != null) user.studentId!,
                          if (user.department != null) user.department!,
                        ].join(' • ');

                        return DataRow(
                          cells: [
                            DataCell(
                              Text(isSelf ? '${user.name} (You)' : user.name),
                            ),
                            DataCell(Text(user.email)),
                            DataCell(Text(meta.isEmpty ? '-' : meta)),
                            DataCell(
                              isSelf
                                  ? Chip(label: Text(user.role))
                                  : isUpdating
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : DropdownButton<String>(
                                          value: AppRoles.all.contains(user.role)
                                              ? user.role
                                              : AppRoles.student,
                                          underline: const SizedBox.shrink(),
                                          items: AppRoles.all
                                              .map(
                                                (role) => DropdownMenuItem<String>(
                                                  value: role,
                                                  child: Text(role),
                                                ),
                                              )
                                              .toList(),
                                          onChanged: (value) {
                                            if (value != null) {
                                              _changeRole(user, value);
                                            }
                                          },
                                        ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
