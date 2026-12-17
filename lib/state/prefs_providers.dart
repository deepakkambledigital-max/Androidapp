import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in main() with the real SharedPreferences instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

class LocalPrefs {
  const LocalPrefs({
    this.newProperties = true,
    this.announcements = true,
    this.analytics = false, // Privacy-first: analytics stays off until opt-in.
  });

  final bool newProperties;
  final bool announcements;
  final bool analytics;
}

/// Customer-controlled notification and analytics preferences.
class LocalPrefsNotifier extends Notifier<LocalPrefs> {
  static const _kNewProperties = 'pref_notify_new_properties';
  static const _kAnnouncements = 'pref_notify_announcements';
  static const _kAnalytics = 'pref_analytics';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  LocalPrefs build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return LocalPrefs(
      newProperties: prefs.getBool(_kNewProperties) ?? true,
      announcements: prefs.getBool(_kAnnouncements) ?? true,
      analytics: prefs.getBool(_kAnalytics) ?? false,
    );
  }

  Future<void> setNewProperties(bool value) async {
    await _prefs.setBool(_kNewProperties, value);
    state = LocalPrefs(
      newProperties: value,
      announcements: state.announcements,
      analytics: state.analytics,
    );
  }

  Future<void> setAnnouncements(bool value) async {
    await _prefs.setBool(_kAnnouncements, value);
    state = LocalPrefs(
      newProperties: state.newProperties,
      announcements: value,
      analytics: state.analytics,
    );
  }

  Future<void> setAnalytics(bool value) async {
    await _prefs.setBool(_kAnalytics, value);
    state = LocalPrefs(
      newProperties: state.newProperties,
      announcements: state.announcements,
      analytics: value,
    );
  }
}

final localPrefsProvider = NotifierProvider<LocalPrefsNotifier, LocalPrefs>(
  LocalPrefsNotifier.new,
);
