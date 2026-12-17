import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/app_notification.dart';

/// Session notification centre. Foreground FCM messages are stored here so the
/// bell icon and Notifications screen have real, live content.
class InAppNotificationsNotifier extends Notifier<List<AppNotification>> {
  @override
  List<AppNotification> build() => const [];

  void add(AppNotification notification) {
    state = [notification, ...state].take(50).toList();
  }

  void markAllRead() {
    state = state.map((n) => n.copyWith(read: true)).toList();
  }

  void clear() {
    state = const [];
  }
}

final inAppNotificationsProvider =
    NotifierProvider<InAppNotificationsNotifier, List<AppNotification>>(
  InAppNotificationsNotifier.new,
);

final unreadNotificationsCountProvider = Provider<int>((ref) {
  return ref.watch(inAppNotificationsProvider).where((n) => !n.read).length;
});
