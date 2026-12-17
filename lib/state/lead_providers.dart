import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/lead.dart';
import '../data/models/user_listing.dart';
import 'auth_providers.dart';
import 'firebase_providers.dart';

final myLeadsProvider = StreamProvider<List<Lead>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const <Lead>[]);
  return ref.watch(leadRepositoryProvider).watchMyLeads(uid);
});

final myListingsProvider = StreamProvider<List<UserListing>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const <UserListing>[]);
  return ref.watch(listingRepositoryProvider).watchMyListings(uid);
});

/// Admin-only streams. Firestore rules deny them for non-admin users.
final allLeadsProvider = StreamProvider<List<Lead>>(
  (ref) => ref.watch(leadRepositoryProvider).watchAllLeads(),
);

final allListingsProvider = StreamProvider<List<UserListing>>(
  (ref) => ref.watch(listingRepositoryProvider).watchAllListings(),
);
