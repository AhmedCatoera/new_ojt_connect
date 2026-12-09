import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../models/app_notification.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import 'common.dart';

/// Shared by the student and employer notification tabs.
class NotificationList extends StatelessWidget {
  const NotificationList({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final userId = context.read<AuthProvider>().user?.id;

    if (provider.loading && provider.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: SkeletonList(count: 4),
      );
    }
    if (provider.error != null && provider.items.isEmpty) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Could not load notifications',
        message: provider.error!,
        action: OutlinedButton(
          onPressed: () {
            if (userId != null) provider.load(userId);
          },
          child: const Text('Retry'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        if (userId != null) await provider.load(userId);
      },
      child: provider.items.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 120),
                EmptyState(
                  icon: Icons.notifications_none,
                  title: 'No notifications yet',
                  message: 'Updates about your applications will show up here.',
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (provider.unreadCount > 0)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: provider.markAllRead,
                      icon: const Icon(Icons.done_all, size: 18),
                      label: const Text('Mark all as read'),
                    ),
                  ),
                for (final n in provider.items) _NotificationTile(n),
              ],
            ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification n;

  const _NotificationTile(this.n);

  IconData _iconFor(NotificationType type) {
    switch (type) {
      case NotificationType.newApplicant:
        return Icons.person_add_alt_1_outlined;
      case NotificationType.statusUpdated:
        return Icons.assignment_turned_in_outlined;
      case NotificationType.newListing:
        return Icons.work_outline;
      case NotificationType.general:
        return Icons.notifications_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AppCard(
      onTap: () => context.read<NotificationProvider>().markRead(n),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: cs.primary.withAlpha(26),
              shape: BoxShape.circle,
            ),
            child: Icon(_iconFor(n.type), color: cs.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  n.title,
                  style: TextStyle(
                    fontWeight: n.read ? FontWeight.w500 : FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  n.body,
                  style: TextStyle(color: cs.onSurfaceVariant, height: 1.35),
                ),
                const SizedBox(height: 6),
                Text(
                  timeAgo(n.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurfaceVariant.withAlpha(180),
                  ),
                ),
              ],
            ),
          ),
          if (!n.read)
            Container(
              margin: const EdgeInsets.only(top: 6),
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
            ),
        ],
      ),
    );
  }
}
