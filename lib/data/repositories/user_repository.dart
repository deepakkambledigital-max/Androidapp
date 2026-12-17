import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_constants.dart';
import '../models/support_models.dart';
import '../services/storage_service.dart';

/// Customer profile operations. Only the authenticated owner can write their doc,
/// and Firestore rules validate that phoneNumber equals the verified auth token.
class UserRepository {
  UserRepository(this._firestore, this._storageService);

  final FirebaseFirestore _firestore;
  final StorageService _storageService;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _firestore.collection(AppConstants.colUsers).doc(uid);

  Stream<AppUser?> watchUser(String uid) =>
      _doc(uid).snapshots().map((snap) => snap.exists ? AppUser.fromDoc(uid, snap.data() ?? const {}) : null);

  Future<AppUser?> getUser(String uid) async {
    final snap = await _doc(uid).get();
    return snap.exists ? AppUser.fromDoc(uid, snap.data() ?? const {}) : null;
  }

  Future<void> updateName(String uid, String name) {
    return _doc(uid).update({
      'name': name.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<String> uploadProfileImage(String uid, XFile image) async {
    final ext = image.path.split('.').last.toLowerCase();
    final safeExt = (ext == 'png' || ext == 'webp') ? ext : 'jpg';
    final url = await _storageService.uploadFile(
      file: image,
      storagePath: 'profile_images/$uid/${DateTime.now().millisecondsSinceEpoch}.$safeExt',
    );
    await _doc(uid).update({
      'profileImage': url,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return url;
  }
}
