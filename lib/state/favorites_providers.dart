import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/support_models.dart';
import 'auth_providers.dart';
import 'firebase_providers.dart';

/// Cloud-synced favourites for the signed-in customer; empty for guests.
final favoritesProvider = StreamProvider<List<FavoriteProperty>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const <FavoriteProperty>[]);
  return ref.watch(favoritesRepositoryProvider).watchFavorites(uid);
});

final favoriteIdsProvider = Provider<Set<String>>((ref) {
  final favorites = ref.watch(favoritesProvider).value ?? const <FavoriteProperty>[];
  return favorites.map((f) => f.propertyId).toSet();
});
