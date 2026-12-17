import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../../core/app_keys.dart';
import '../../core/constants/app_constants.dart';
import '../models/app_notification.dart';

/// FCM integration using firebase_messaging 17's installation-ID registration API.
///
/// Customers subscribe to `new_properties` and `announcements`; logged-in users
/// also subscribe to `user_<uid>` for listing review updates; admins subscribe
/// to `admin_alerts`. Topic messages contain no customer PII - the admin app
/// loads details from claim-protected Firestore after opening.
class NotificationService {
  NotificationService();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final List<StreamSubscription<dynamic>> _subscriptions = [];
  String? _installationId;
  String? _currentUid;
  bool _initialized = false;
  bool _adminAlertsSubscribed = false;
  bool _newPropsSubscribed = false;
  bool _announcementsSubscribed = false;

  /// Called for every foreground message so the app can update its in-app list.
  void Function(AppNotification notification)? onInAppNotification;

  /// Called when a notification is tapped. [route] is a validated in-app path.
  void Function(String route)? onOpenRoute;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _messaging.requestPermission(alert: true, badge: true, sound: true);
    } catch (error) {
      debugPrint('FCM permission request failed: $error');
    }

    // React to registration updates (FID) before calling register().
    _subscriptions.add(_messaging.onRegistered.listen((fid) {
      _installationId = fid;
      unawaited(_saveRegistration(fid));
    }, onError: (Object e) => debugPrint('FCM onRegistered error: $e')));

    try {
      await _messaging.register();
    } catch (error) {
      debugPrint('FCM register failed: $error');
    }

    _subscriptions.add(FirebaseMessaging.onMessage.listen(_handleForeground));
    _subscriptions.add(FirebaseMessaging.onMessageOpenedApp.listen(_handleOpened));

    try {
      final initial = await _messaging.getInitialMessage();
      if (initial != null) _handleOpened(initial);
    } catch (error) {
      debugPrint('FCM initial message error: $error');
    }
  }

  Future<void> _saveRegistration(String fid) async {
    try {
      await _firestore.collection(AppConstants.colFcmRegistrations).doc(fid).set({
        'installationId': fid,
        'userId': _currentUid ?? '',
        'platform': 'android',
        'appVersion': '1.0.0',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      debugPrint('FCM registration save failed: $error');
    }
  }

  Future<void> _setTopic(String topic, bool subscribe, {required bool current}) async {
    if (subscribe == current) return;
    try {
      if (subscribe) {
        await _messaging.subscribeToTopic(topic);
      } else {
        await _messaging.unsubscribeFromTopic(topic);
      }
    } catch (error) {
      debugPrint('FCM topic "$topic" update failed: $error');
    }
  }

  /// Syncs optional notification topics with the customer's saved preferences.
  Future<void> syncPreferences({required bool newProperties, required bool announcements}) async {
    await _setTopic(AppConstants.topicNewProperties, newProperties, current: _newPropsSubscribed);
    _newPropsSubscribed = newProperties;
    await _setTopic('announcements', announcements, current: _announcementsSubscribed);
    _announcementsSubscribed = announcements;
  }

  /// Updates user-specific and admin topics after login/logout or claim refresh.
  Future<void> updateUser(String? uid, {required bool isAdmin}) async {
    if (_currentUid != uid) {
      if (_currentUid != null) {
        try {
          await _messaging.unsubscribeFromTopic(AppConstants.topicForUser(_currentUid!));
        } catch (_) {}
      }
      _currentUid = uid;
      if (uid != null) {
        try {
          await _messaging.subscribeToTopic(AppConstants.topicForUser(uid));
        } catch (_) {}
      }
      final fid = _installationId;
      if (fid != null) unawaited(_saveRegistration(fid));
    }
    await _setTopic(AppConstants.topicAdminAlerts, isAdmin && uid != null, current: _adminAlertsSubscribed);
    _adminAlertsSubscribed = isAdmin && uid != null;
  }

  String? _routeFor(RemoteMessage message) {
    final propertyId = message.data['propertyId'];
    if (propertyId is String && propertyId.isNotEmpty) return '/property/$propertyId';
    final route = message.data['route'];
    if (route is String &&
        (route.startsWith('/property/') ||
            route.startsWith('/admin') ||
            route == '/home' ||
            route == '/profile' ||
            route == '/notifications')) {
      return route;
    }
    return null;
  }

  AppNotification _toAppNotification(RemoteMessage message) {
    final notification = message.notification;
    final title = notification?.title ?? (message.data['title'] as String?) ?? 'Rohit Properties';
    final body = notification?.body ?? (message.data['body'] as String?) ?? '';
    return AppNotification(
      id: message.messageId ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      body: body,
      route: _routeFor(message),
      receivedAt: DateTime.now(),
    );
  }

  void _handleForeground(RemoteMessage message) {
    final item = _toAppNotification(message);
    onInAppNotification?.call(item);
    final messenger = scaffoldMessengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700, fontFamily: 'Poppins')),
              if (item.body.isNotEmpty) Text(item.body, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ),
          action: item.route == null
              ? null
              : SnackBarAction(
                  label: 'Paha',
                  onPressed: () => onOpenRoute?.call(item.route!),
                ),
        ),
      );
  }

  void _handleOpened(RemoteMessage message) {
    final route = _routeFor(message);
    if (route != null) onOpenRoute?.call(route);
  }

  Future<void> dispose() async {
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    _subscriptions.clear();
  }
}
