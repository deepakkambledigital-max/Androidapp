import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app_keys.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/models/app_notification.dart';
import 'data/services/notification_service.dart';
import 'state/auth_providers.dart';
import 'state/firebase_providers.dart';
import 'state/notification_providers.dart';
import 'state/prefs_providers.dart';

/// Root widget. Connects Firebase Cloud Messaging foreground messages and
/// notification taps to the in-app notification list and GoRouter, and keeps
/// notification topics and analytics consent in sync with user preferences.
class RohitPropertiesApp extends ConsumerStatefulWidget {
  const RohitPropertiesApp({super.key});

  @override
  ConsumerState<RohitPropertiesApp> createState() => _RohitPropertiesAppState();
}

class _RohitPropertiesAppState extends ConsumerState<RohitPropertiesApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_bootstrapMessaging()));
  }

  Future<void> _bootstrapMessaging() async {
    if (!mounted) return;
    final prefs = ref.read(localPrefsProvider);
    final NotificationService service;
    try {
      service = ref.read(notificationServiceProvider);
    } catch (error) {
      debugPrint('Notification service init skipped: $error');
      return;
    }
    service.onInAppNotification = (AppNotification item) {
      if (mounted) ref.read(inAppNotificationsProvider.notifier).add(item);
    };
    service.onOpenRoute = _openRoute;
    await service.initialize();
    await service.syncPreferences(newProperties: prefs.newProperties, announcements: prefs.announcements);
    try {
      await ref.read(analyticsServiceProvider).setEnabled(prefs.analytics);
    } catch (_) {}
    final uid = ref.read(currentUidProvider);
    final isAdmin = ref.read(adminStatusProvider).value == true;
    await service.updateUser(uid, isAdmin: isAdmin);
  }

  void _openRoute(String route) {
    if (!mounted) return;
    final router = ref.read(routerProvider);
    var current = '';
    try {
      current = router.routerDelegate.currentConfiguration.uri.path;
    } catch (_) {}
    void navigate() {
      if (!mounted) return;
      if (route == '/home' || route == '/profile' || route == '/notifications' || route.startsWith('/admin')) {
        router.go(route);
      } else {
        router.push(route);
      }
    }

    if (current == '/splash') {
      Future<void>.delayed(const Duration(milliseconds: 2200), navigate);
    } else {
      navigate();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<bool>>(adminStatusProvider, (previous, next) {
      final uid = ref.read(currentUidProvider);
      ref.read(notificationServiceProvider).updateUser(uid, isAdmin: next.value == true);
    });

    ref.listen<String?>(currentUidProvider, (previous, next) {
      if (next == null) {
        ref.read(inAppNotificationsProvider.notifier).clear();
      }
      final isAdmin = ref.read(adminStatusProvider).value == true;
      ref.read(notificationServiceProvider).updateUser(next, isAdmin: isAdmin);
    });

    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Rohit Properties',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      scaffoldMessengerKey: scaffoldMessengerKey,
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: 0.9,
        maxScaleFactor: 1.2,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
