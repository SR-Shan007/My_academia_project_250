import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/notice_model.dart';
import '../../models/user_model.dart';
import '../../services/notice_service.dart';

class TeacherNoticesScreen extends StatefulWidget {
  const TeacherNoticesScreen({super.key, required this.courseIds});

  final Set<String> courseIds;

  @override
  State<TeacherNoticesScreen> createState() => _TeacherNoticesScreenState();
}

class _TeacherNoticesScreenState extends State<TeacherNoticesScreen> {
  final _service = NoticeService();
  final _searchCtrl = TextEditingController();
  String _query = '';
  String? _category;
  int _retrySeed = 0;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: const Text('Notices')),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: SearchField(
                  controller: _searchCtrl,
                  hintText: 'Search notices...',
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  children: [
                    CategoryChip(
                      label: 'All',
                      selected: _category == null,
                      onTap: () => setState(() => _category = null),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ...NoticeCategories.all.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: CategoryChip(
                          label: NoticeCategories.label(c),
                          color: AppColors.noticeCategoryColor(c),
                          selected: _category == c,
                          onTap: () => setState(() => _category = c),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: StreamBuilder<List<NoticeModel>>(
                  key: ValueKey(_retrySeed),
                  stream: _service.watchAllNotices(),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const LoadingView();
                    }
                    if (snap.hasError) {
                      return ErrorState(
                        message: 'Could not load notices.',
                        retry: () => setState(() => _retrySeed++),
                      );
                    }

                    var list = NoticeService.filterForUser(
                      all: snap.data ?? const <NoticeModel>[],
                      user: user,
                      courseIds: widget.courseIds,
                    );
                    if (_category != null) {
                      list =
                          list.where((n) => n.category == _category).toList();
                    }
                    if (_query.isNotEmpty) {
                      list = list
                          .where(
                            (n) =>
                                n.title.toLowerCase().contains(_query) ||
                                n.body.toLowerCase().contains(_query),
                          )
                          .toList();
                    }

                    if (list.isEmpty) {
                      return const EmptyState(
                        icon: Icons.campaign_outlined,
                        message: 'No notices found.',
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: list.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final n = list[index];
                        return AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CategoryChip(
                                    label: NoticeCategories.label(n.category),
                                    color: AppColors.noticeCategoryColor(
                                      n.category,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    AppUtils.formatShortDate(n.createdAt),
                                    style:
                                        Theme.of(context).textTheme.labelSmall,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                n.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(n.body),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
