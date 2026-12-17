import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';
import '../models/banner_item.dart';
import '../services/storage_service.dart';

/// Public banners and admin banner management.
class BannerRepository {
  BannerRepository(this._firestore, this._storage);
  final FirebaseFirestore _firestore;
  final StorageService _storage;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection(AppConstants.colBanners);

  String newBannerId() => _col.doc().id;

  /// Banners are a tiny collection, so they are sorted client-side after read.
  Stream<List<BannerItem>> watchActiveBanners() {
    return _col.snapshots().map((snap) {
      final items = snap.docs
          .map((d) => BannerItem.fromDoc(d.id, d.data()))
          .where((b) => b.isActive && b.title.trim().isNotEmpty)
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return items;
    });
  }

  Stream<List<BannerItem>> watchAllForAdmin() {
    return _col.snapshots().map((snap) {
      return snap.docs.map((d) => BannerItem.fromDoc(d.id, d.data())).toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    });
  }

  Future<void> saveBanner(BannerItem banner) async {
    final data = banner.toMap()..['updatedAt'] = FieldValue.serverTimestamp();
    if (banner.id.startsWith('default_')) {
      // Defaults are local only; saving creates a fresh admin-managed doc.
      data['bannerId'] = newBannerId();
      await _col.doc(data['bannerId'] as String).set(data);
    } else {
      await _col.doc(banner.id).set(data, SetOptions(merge: true));
    }
  }

  Future<void> deleteBanner(BannerItem banner) async {
    await _col.doc(banner.id).delete();
    if (banner.imageUrl.isNotEmpty) {
      await _storage.deleteByUrl(banner.imageUrl);
    }
  }
}
