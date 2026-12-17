import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';
import '../models/property.dart';
import '../models/property_filter.dart';
import '../services/storage_service.dart';

class PropertyPageResult {
  const PropertyPageResult({required this.items, required this.lastDocument, required this.hasMore});
  final List<Property> items;
  final DocumentSnapshot<Map<String, dynamic>>? lastDocument;
  final bool hasMore;
}

/// All property reads and admin writes. Admin writes are enforced by Firestore
/// rules through the `admin` custom claim on the server.
class PropertyRepository {
  PropertyRepository(this._firestore, this._storage);

  final FirebaseFirestore _firestore;
  final StorageService _storage;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection(AppConstants.colProperties);

  String newPropertyId() => _col.doc().id;

  /// Public paginated query. Only available properties are returned so the
  /// composite indexes in firestore.indexes.json cover every sort order.
  Future<PropertyPageResult> fetchPage({
    required PropertySort sort,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int limit = AppConstants.propertyPageSize,
  }) async {
    Query<Map<String, dynamic>> query = _col
        .where('availabilityStatus', isEqualTo: AvailabilityStatus.available)
        .orderBy(sort.field, descending: sort.descending)
        .limit(limit);
    if (startAfter != null) query = query.startAfterDocument(startAfter);
    final snap = await query.get();
    final items = snap.docs.map((d) => Property.fromDoc(d.id, d.data())).toList();
    return PropertyPageResult(
      items: items,
      lastDocument: snap.docs.isEmpty ? null : snap.docs.last,
      hasMore: snap.docs.length == limit,
    );
  }

  Stream<List<Property>> watchFeatured() {
    return _col
        .where('isFeatured', isEqualTo: true)
        .where('availabilityStatus', isEqualTo: AvailabilityStatus.available)
        .orderBy('createdAt', descending: true)
        .limit(8)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Property.fromDoc(d.id, d.data())).toList());
  }

  Stream<Property?> watchProperty(String id) {
    return _col.doc(id).snapshots().map(
          (snap) => snap.exists ? Property.fromDoc(snap.id, snap.data() ?? const {}) : null,
        );
  }

  Future<Property?> getProperty(String id) async {
    final snap = await _col.doc(id).get();
    return snap.exists ? Property.fromDoc(snap.id, snap.data() ?? const {}) : null;
  }

  /// Similar properties: same category, available, current item excluded,
  /// same locality ranked first. Only a small number of docs are read.
  Future<List<Property>> fetchSimilar(Property property, {int limit = 6}) async {
    final snap = await _col.where('category', isEqualTo: property.category).limit(12).get();
    final items = snap.docs
        .map((d) => Property.fromDoc(d.id, d.data()))
        .where((p) => p.id != property.id && p.isAvailable)
        .toList();
    items.sort((a, b) {
      final sameA = a.location.toLowerCase() == property.location.toLowerCase() ? 0 : 1;
      final sameB = b.location.toLowerCase() == property.location.toLowerCase() ? 0 : 1;
      if (sameA != sameB) return sameA.compareTo(sameB);
      return (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000));
    });
    return items.take(limit).toList();
  }

  Stream<List<Property>> watchAllForAdmin() {
    return _col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Property.fromDoc(d.id, d.data())).toList());
  }

  Future<void> createProperty(Property property, {required String createdBy}) async {
    final ref = _col.doc(property.id);
    final data = property.copyWith(createdBy: createdBy).toMap()..remove('images');
    data['images'] = property.images;
    data['propertyId'] = ref.id;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();
    await ref.set(data);
  }

  Future<void> updateProperty(Property property) async {
    final data = property.toMap();
    data['propertyId'] = property.id;
    data['updatedAt'] = FieldValue.serverTimestamp();
    await _col.doc(property.id).update(data);
  }

  Future<void> updateFields(String id, Map<String, dynamic> fields) {
    return _col.doc(id).update({...fields, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> deleteProperty(Property property) async {
    await _col.doc(property.id).delete();
    await _storage.deleteAll(property.images);
  }
}
