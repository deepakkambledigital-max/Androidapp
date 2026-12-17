import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/admin_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/banner_repository.dart';
import '../data/repositories/config_repository.dart';
import '../data/repositories/favorites_repository.dart';
import '../data/repositories/lead_repository.dart';
import '../data/repositories/listing_repository.dart';
import '../data/repositories/property_repository.dart';
import '../data/repositories/user_repository.dart';
import '../data/services/analytics_service.dart';
import '../data/services/auth_service.dart';
import '../data/services/notification_service.dart';
import '../data/services/storage_service.dart';

/// Firebase SDK entry points. They are only read after Firebase.initializeApp
/// succeeds (see main.dart), so a missing google-services.json never crashes.
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);
final firestoreProvider = Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);
final firebaseStorageProvider = Provider<FirebaseStorage>((ref) => FirebaseStorage.instance);
final firebaseFunctionsProvider = Provider<FirebaseFunctions>(
  (ref) => FirebaseFunctions.instanceFor(region: 'asia-south1'),
);
final firebaseAnalyticsProvider = Provider<FirebaseAnalytics>((ref) => FirebaseAnalytics.instance);

final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(ref.watch(firebaseStorageProvider)),
);
final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(ref.watch(firebaseAuthProvider)),
);
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(authServiceProvider), ref.watch(firestoreProvider)),
);
final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(ref.watch(firestoreProvider), ref.watch(storageServiceProvider)),
);
final propertyRepositoryProvider = Provider<PropertyRepository>(
  (ref) => PropertyRepository(ref.watch(firestoreProvider), ref.watch(storageServiceProvider)),
);
final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => FavoritesRepository(ref.watch(firestoreProvider)),
);
final leadRepositoryProvider = Provider<LeadRepository>(
  (ref) => LeadRepository(ref.watch(firestoreProvider)),
);
final listingRepositoryProvider = Provider<ListingRepository>(
  (ref) => ListingRepository(ref.watch(firestoreProvider), ref.watch(storageServiceProvider)),
);
final bannerRepositoryProvider = Provider<BannerRepository>(
  (ref) => BannerRepository(ref.watch(firestoreProvider), ref.watch(storageServiceProvider)),
);
final configRepositoryProvider = Provider<ConfigRepository>(
  (ref) => ConfigRepository(ref.watch(firestoreProvider)),
);
final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(firestoreProvider), ref.watch(firebaseFunctionsProvider)),
);
final analyticsServiceProvider = Provider<AnalyticsService>(
  (ref) => AnalyticsService(ref.watch(firebaseAnalyticsProvider)),
);
final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService();
  ref.onDispose(service.dispose);
  return service;
});
