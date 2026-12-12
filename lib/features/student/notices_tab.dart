import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/batch_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/notice_model.dart';
import '../../models/user_model.dart';
import '../../services/batch_service.dart';
import '../../services/enrollment_service.dart';
import '../../services/notice_service.dart';

class StudentNoticesTab extends StatefulWidget {
  const StudentNoticesTab({super.key});

  @override
  State<StudentNoticesTab> createState() => _StudentNoticesTabState();
}

class _StudentNoticesTabState extends State<StudentNoticesTab> {
  final _enrollmentService = EnrollmentService();
  final _batchService = BatchService();
  final _noticeService = NoticeService();
  final _searchController = TextEditingController();
  final Set<String> _expandedIds = <String>{};

  String _query = '';
  String? _selectedCategory;
  int _retrySeed = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();

    return StreamBuilder<BatchModel?>(
      stream: _batchService.watchBatch(user.batch),
      builder: (context, batchSnap) {
        final studentSemesterId = batchSnap.data?.semesterId;

        return StreamBuilder<List<EnrollmentModel>>(
          key: ValueKey(_retrySeed),
          stream: _enrollmentService.watchEnrollmentsForStudent(user.uid),
          builder: (context, enrollSnap) {
            final enrolledIds = (enrollSnap.data ?? const <EnrollmentModel>[])
                .map((e) => e.courseId)
                .toSet();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: SearchField(
                    controller: _searchController,
                    hintText: 'Search notices...',
                    onChanged: (v) =>
                        setState(() => _query = v.trim().toLowerCase()),
                  ),
                ),
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    children: [
                      CategoryChip(
                        label: 'All',
                        selected: _selectedCategory == null,
                        onTap: () => setState(() => _selectedCategory = null),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      ...NoticeCategories.all.map(
                        (cat) => Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: CategoryChip(
                            label: NoticeCategories.label(cat),
                            color: AppColors.noticeCategoryColor(cat),
                            selected: _selectedCategory == cat,
                            onTap: () =>
                                setState(() => _selectedCategory = cat),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Expanded(
                  child: StreamBuilder<List<NoticeModel>>(
                    stream: _noticeService.watchAllNotices(),
                    builder: (context, noticeSnap) {
                      if (noticeSnap.connectionState ==
                          ConnectionState.waiting) {
                        return const LoadingView(message: 'Loading notices...');
                      }
                      if (noticeSnap.hasError) {
                        return ErrorState(
                          message: 'Could not load notices.',
                          retry: () => setState(() => _retrySeed++),
                        );
                      }

                      var visible = NoticeService.filterForUser(
                        all: noticeSnap.data ?? const <NoticeModel>[],
                        user: user,
                        courseIds: enrolledIds,
                        studentSemesterId: studentSemesterId,
                      );

                      if (_selectedCategory != null) {
                        visible = visible
                            .where((n) => n.category == _selectedCategory)
                            .toList();
                      }
                      if (_query.isNotEmpty) {
                        visible = visible
                            .where(
                              (n) =>
                                  n.title.toLowerCase().contains(_query) ||
                                  n.body.toLowerCase().contains(_query),
                            )
                            .toList();
                      }

                      if (visible.isEmpty) {
                        return const EmptyState(
                          icon: Icons.campaign_outlined,
                          message: 'No matching notices found.',
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        itemCount: visible.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final notice = visible[index];
                          final expanded = _expandedIds.contains(notice.id);
                          final theme = Theme.of(context);

                          return AppCard(
                            onTap: () {
                              setState(() {
                                if (expanded) {
                                  _expandedIds.remove(notice.id);
                                } else {
                                  _expandedIds.add(notice.id);
                                }
                              });
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CategoryChip(
                                      label: NoticeCategories.label(
                                        notice.category,
                                      ),
                                      color: AppColors.noticeCategoryColor(
                                        notice.category,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      AppUtils.formatShortDate(
                                        notice.createdAt,
                                      ),
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        notice.title,
                                        style: theme.textTheme.titleMedium,
                                      ),
                                    ),
                                    Icon(
                                      expanded
                                          ? Icons.expand_less
                                          : Icons.expand_more,
                                    ),
                                  ],
                                ),
                                if (expanded) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    notice.body,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ],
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
    );
  }
}
