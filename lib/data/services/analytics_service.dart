import 'package:firebase_analytics/firebase_analytics.dart';

/// Privacy-conscious analytics wrapper. Never log names, phone numbers, OTPs,
/// message bodies or free-text customer content. Only coarse, non-identifying
/// events are recorded, and the customer can opt out from Profile.
class AnalyticsService {
  AnalyticsService(this._analytics);
  final FirebaseAnalytics _analytics;

  Future<void> setEnabled(bool enabled) async {
    try {
      await _analytics.setAnalyticsCollectionEnabled(enabled);
    } catch (_) {
      // Analytics must never break the customer experience.
    }
  }

  Future<void> logPropertyView(String category, String transactionType) async {
    try {
      await _analytics.logEvent(
        name: 'property_view',
        parameters: {'category': category, 'transaction_type': transactionType},
      );
    } catch (_) {}
  }

  Future<void> logSearch({bool hasQuery = false, int filterCount = 0}) async {
    try {
      await _analytics.logEvent(
        name: 'property_search',
        parameters: {'has_query': hasQuery ? 1 : 0, 'filter_count': filterCount},
      );
    } catch (_) {}
  }

  Future<void> logLeadStarted(String leadType) async {
    try {
      await _analytics.logEvent(name: 'lead_started', parameters: {'lead_type': leadType});
    } catch (_) {}
  }
}

