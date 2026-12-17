import 'package:flutter/material.dart';

/// Global keys allow FCM notification taps and in-app banners to reach the
/// active GoRouter and ScaffoldMessenger without holding a stale router instance.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
