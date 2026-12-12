import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/batch_model.dart';
import '../../models/notification_model.dart';
import '../../models/user_model.dart';
import '../../services/batch_service.dart';
import '../../services/notification_service.dart';
import '../../services/user_service.dart';
import '../constants.dart';
import '../utils.dart';
import 'app_card.dart';
import 'empty_state.dart';
import 'error_state.dart';
import 'loading_view.dart';

class NotificationBell extends StatelessWidget {
  const NotificationBell({
    super.key,
    required this.courseIds,
    this.onTap,
  });

  final Set<String> courseIds;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final service = NotificationService();
    final batchService = BatchService();

    return StreamBuilder<BatchModel?>(
      stream: user.isStudent ? batchService.watchBatch(user.batch) : Stream.value(null),
      builder: (context, batchSnap) {
        final studentSemId = batchSnap.data?.semesterId;

        return StreamBuilder<List<NotificationModel>>(
          stream: service.watchRecent(),
          builder: (context, snapshot) {
            final visible = NotificationService.filterForUser(
              all: snapshot.data ?? const <NotificationModel>[],
              user: user,
              courseIds: courseIds,
              studentSemesterId: studentSemId,
            );
            final unread = NotificationService.unreadCount(
              visible: visible,
              lastReadAt: user.lastNotificationsReadAt,
            );

            return Semantics(
              button: true,
              label: unread > 0
                  ? 'Notifications, $unread unread'
                  : 'Notifications',
              child: IconButton(
                tooltip: unread > 0
                    ? 'Notifications ($unread unread)'
                    : 'Notifications',
                onPressed: onTap ??
                    () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => NotificationsScreen(
                            courseIds: courseIds,
                            user: user,
                            studentSemesterId: studentSemId,
                          ),
                        ),
                      );
                    },
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text(unread > 99 ? '99+' : '$unread'),
                  child: const Icon(Icons.notifications_outlined),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.courseIds,
    required this.user,
    this.studentSemesterId,
    this.embedded = false,
  });

  final Set<String> courseIds;
  final UserModel user;
  final String? studentSemesterId;
  final bool embedded;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _service = NotificationService();
  int _retrySeed = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<UserService>().markNotificationsRead(widget.user.uid);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final body = StreamBuilder<List<NotificationModel>>(
      key: ValueKey(_retrySeed),
      stream: _service.watchRecent(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading notifications...');
        }
        if (snapshot.hasError) {
          return ErrorState(
            message: 'Could not load notifications.',
            retry: () => setState(() => _retrySeed++),
          );
        }

        final visible = NotificationService.filterForUser(
          all: snapshot.data ?? const <NotificationModel>[],
          user: widget.user,
          courseIds: widget.courseIds,
          studentSemesterId: widget.studentSemesterId,
        );

        if (visible.isEmpty) {
          return const EmptyState(
            icon: Icons.notifications_none,
            message: 'No notifications yet.',
          );
        }

        final theme = Theme.of(context);
        return ListView.separated(
          padding: widget.embedded
              ? EdgeInsets.zero
              : const EdgeInsets.all(AppSpacing.lg),
          itemCount: visible.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final item = visible[index];
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(item.body, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    AppUtils.formatDateTime(item.createdAt),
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
    );

    if (widget.embedded) return body;

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: SafeArea(child: body),
      ),
    );
  }
}
