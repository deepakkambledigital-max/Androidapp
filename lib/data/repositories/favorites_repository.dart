import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';
import '../models/property.dart';
import '../models/support_models.dart';

/// Cloud-synced favourites: users/{uid}/favorites/{propertyId}.
/// Rules allow only the signed-in owner to read/write their own sub-collection.
class FavoritesRepository {
  FavoritesRepository(this._firestore);
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _firestore.collection(AppConstants.colUsers).doc(uid).collection(AppConstants.subFavorites);

  Stream<List<FavoriteProperty>> watchFavorites(String uid) {
    return _col(uid)
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => FavoriteProperty.fromDoc(d.id, d.data())).toList());
  }

  Future<void> addFavorite(String uid, Property property) {
    return _col(uid).doc(property.id).set({
      ...FavoriteProperty.fromProperty(property).toMap(),
      'addedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeFavorite(String uid, String propertyId) {
    return _col(uid).doc(propertyId).delete();
  }

  Future<bool> isFavorite(String uid, String propertyId) async {
    final snap = await _col(uid).doc(propertyId).get();
    return snap.exists;
  }
}
