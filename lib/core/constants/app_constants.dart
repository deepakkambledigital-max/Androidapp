/// Central, non-secret application constants.
class AppConstants {
  AppConstants._();

  static const String appName = 'Rohit Properties';
  static const String tagline = 'तुमच्या स्वप्नांना मिळवा हक्काचा पत्ता';
  static const String ownerName = 'Rohit';

  /// Business contact numbers. These are contact details, not credentials.
  static const String ownerPhoneNational = '8390439957';
  static const String ownerPhoneE164 = '+918390439957';
  static const String ownerWhatsAppNumber = '918390439957';
  static const String contactPhoneNational = '7385762163';

  /// FCM topics used by Cloud Functions and the app.
  static const String topicNewProperties = 'new_properties';
  static const String topicAdminAlerts = 'admin_alerts';
  static String topicForUser(String uid) => 'user_$uid';

  /// Firestore collection names.
  static const String colUsers = 'users';
  static const String colProperties = 'properties';
  static const String colLeads = 'leads';
  static const String colUserListings = 'user_listings';
  static const String colRedevelopmentLeads = 'redevelopment_leads';
  static const String colJointVentureLeads = 'joint_venture_leads';
  static const String colBanners = 'banners';
  static const String colAppSettings = 'app_settings';
  static const String colAppConfig = 'app_config';
  static const String colFcmRegistrations = 'fcm_registrations';
  static const String colDeletionRequests = 'deletion_requests';

  /// Sub-collection under users/{uid}.
  static const String subFavorites = 'favorites';

  static const int propertyPageSize = 10;
  static const int maxListingImages = 5;
  static const int maxPropertyImages = 8;
  static const int maxImageBytes = 5 * 1024 * 1024;
}
