import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_constants.dart';
import '../models/lead.dart';
import '../models/property.dart';
import '../models/support_models.dart';
import '../models/user_listing.dart';
import '../services/storage_service.dart';

/// Customer property submissions. Images are uploaded to a per-user, per-listing
/// Storage path, then the listing and a List Property lead are written atomically.
class ListingRepository {
  ListingRepository(this._firestore, this._storage);
  final FirebaseFirestore _firestore;
  final StorageService _storage;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection(AppConstants.colUserListings);

  String newListingId() => _col.doc().id;

  Future<UserListing> submitListing({
    required AppUser user,
    required String ownerName,
    required String verifiedMobileNumber,
    required String additionalContact,
    required Property propertyDetails,
    required List<XFile> images,
    required String leadMessage,
    String? listingIdOverride,
    void Function(double progress)? onProgress,
  }) async {
    if (user.phoneNumber != verifiedMobileNumber) {
      throw StateError('Verified mobile number match nahi karat. Punha login kara.');
    }
    final listingId = listingIdOverride ?? newListingId();
    final uploadedUrls = <String>[];
    try {
      for (var i = 0; i < images.length; i++) {
        final xfile = images[i];
        final rawExt = xfile.path.contains('.') ? xfile.path.split('.').last.toLowerCase() : 'jpg';
        final ext = (rawExt == 'png' || rawExt == 'webp' || rawExt == 'jpg' || rawExt == 'jpeg') ? rawExt : 'jpg';
        final url = await _storage.uploadFile(
          file: xfile,
          storagePath: 'user_listings/${user.uid}/$listingId/img_$i.$ext',
          onProgress: (p) => onProgress?.call((i + p) / images.length),
        );
        uploadedUrls.add(url);
      }
    } catch (_) {
      await _storage.deleteAll(uploadedUrls);
      rethrow;
    }

    final listing = UserListing(
      id: listingId,
      userId: user.uid,
      ownerName: ownerName,
      verifiedMobileNumber: verifiedMobileNumber,
      additionalContact: additionalContact,
      propertyDetails: propertyDetails.copyWith(images: uploadedUrls),
      images: uploadedUrls,
      status: ListingStatus.pending,
    );
    final leadRef = _firestore.collection(AppConstants.colLeads).doc();
    final batch = _firestore.batch();
    batch.set(_col.doc(listingId), {
      ...listing.toCreateMap(),
      'status': ListingStatus.pending,
      'rejectionReason': '',
      'adminNotes': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(leadRef, {
      'leadId': leadRef.id,
      'userId': user.uid,
      'name': ownerName,
      'verifiedMobileNumber': user.phoneNumber,
      'leadType': LeadType.listProperty,
      'propertyId': listingId,
      'propertyTitle': propertyDetails.title,
      'location': propertyDetails.displayLocation,
      'message': leadMessage,
      'status': LeadStatus.fresh,
      'adminNotes': '',
      'whatsappHandoffInitiated': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return listing;
  }

  Stream<List<UserListing>> watchMyListings(String uid) {
    return _col
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => UserListing.fromDoc(d.id, d.data())).toList());
  }

  /// Admin-only: rules reject this for customers.
  Stream<List<UserListing>> watchAllListings() {
    return _col
        .orderBy('createdAt', descending: true)
        .limit(300)
        .snapshots()
        .map((snap) => snap.docs.map((d) => UserListing.fromDoc(d.id, d.data())).toList());
  }
}
