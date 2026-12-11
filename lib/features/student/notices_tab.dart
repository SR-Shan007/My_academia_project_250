import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/notice_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/notice_service.dart';

class StudentNoticesTab extends StatefulWidget {
  const StudentNoticesTab({super.key});

  @override
  State<StudentNoticesTab> createState() => _StudentNoticesTabState();
}

class _StudentNoticesTabState extends State<StudentNoticesTab> {
  final _courseService = CourseService();
  final _noticeService = NoticeService();
  final Set<String> _expandedIds = <String>{};
  int _retrySeed = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();

    return StreamBuilder<List<EnrollmentModel>>(
      key: ValueKey(_retrySeed),
      stream: _courseService.watchEnrollmentsForStudent(user.uid),
      builder: (context, enrollSnap) {
        if (enrollSnap.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading notices...');
        }
        if (enrollSnap.hasError) {
          return ErrorState(
            message: 'Could not load your courses.',
            retry: () => setState(() => _retrySeed++),
          );
        }

        final enrolledIds =
            (enrollSnap.data ?? const <EnrollmentModel>[]).map((e) => e.courseId).toSet();

        return StreamBuilder<List<CourseModel>>(
          stream: _courseService.watchAllCourses(),
          builder: (context, courseSnap) {
            final coursesById = {
              for (final c in courseSnap.data ?? const <CourseModel>[]) c.id: c,
            };

            return StreamBuilder<List<NoticeModel>>(
              stream: _noticeService.watchAllNotices(),
              builder: (context, noticeSnap) {
                if (noticeSnap.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (noticeSnap.hasError) {
                  return ErrorState(
                    message: 'Could not load notices.',
                    retry: () => setState(() => _retrySeed++),
                  );
                }

                final visible = (noticeSnap.data ?? const <NoticeModel>[])
                    .where(
                      (n) => n.isGeneral || enrolledIds.contains(n.courseId),
                    )
                    .toList();

                if (visible.isEmpty) {
                  return const EmptyState(
                    icon: Icons.campaign_outlined,
                    message: 'No notices posted yet.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: visible.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final notice = visible[index];
                    final isExpanded = _expandedIds.contains(notice.id);
                    final course = notice.courseId != null
                        ? coursesById[notice.courseId!]
                        : null;
                    final scopeLabel =
                        course != null ? course.code : 'General';
                    final theme = Theme.of(context);

                    return AppCard(
                      onTap: () {
                        setState(() {
                          if (isExpanded) {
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  notice.title,
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              Icon(
                                isExpanded
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '$scopeLabel • ${AppUtils.formatDate(notice.createdAt)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (isExpanded) ...[
                            const SizedBox(height: AppSpacing.md),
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
            );
          },
        );
      },
    );
  }
}
