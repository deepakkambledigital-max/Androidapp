import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/app_notification.dart';
import '../../../state/notification_providers.dart';

/// In-app notification centre. Foreground FCM messages (new properties,
/// announcements, listing review updates) appear here live during the session.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(inAppNotificationsProvider);
    final unread = ref.watch(unreadNotificationsCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () => ref.read(inAppNotificationsProvider.notifier).markAllRead(),
              child: const Text('Mark all read'),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: items.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'Aata kuthlihi notification nahi',
              message: 'Navi properties, important announcements aani tumchi listing che review updates ithe live dikhenge.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              itemCount: items.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (index == items.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Center(
                      child: Text(
                        'Notifications is session sathi aahet. App band hone var list clear hoti.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5),
                      ),
                    ),
                  );
                }
                final item = items[index];
                return RepaintBoundary(child: _NotificationCard(
                  notification: item,
                  onTap: () {
                    ref.read(inAppNotificationsProvider.notifier).markAllRead();
                    if (item.route != null) context.push(item.route!);
                  },
                ));
              },
            ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.notification, required this.onTap});
  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = !notification.read;
    return AppCard(
      padding: const EdgeInsets.all(13),
      radius: 18,
      color: unread ? const Color(0xFFFFFDF5) : Colors.white,
      borderColor: unread ? const Color(0xFFF2E2B0) : AppColors.border,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: unread ? const Color(0xFFFFF3C4) : const Color(0xFFF1F4F9), shape: BoxShape.circle),
            child: Icon(Icons.notifications_rounded, size: 19, color: unread ? AppColors.goldDeep : AppColors.textSecondary),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        notification.title,
                        style: TextStyle(fontFamily: 'Poppins', fontWeight: unread ? FontWeight.w600 : FontWeight.w500, fontSize: 13.5, color: AppColors.navy, height: 1.3),
                      ),
                    ),
                    if (unread)
                      Container(
                        margin: const EdgeInsets.only(left: 8, top: 5),
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
                      ),
                  ],
                ),
                if (notification.body.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(notification.body, style: const TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.textSecondary)),
                ],
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(timeAgo(notification.receivedAt), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                    if (notification.route != null) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 13, color: AppColors.royal),
                      const SizedBox(width: 2),
                      const Text('Open', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.royal)),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
