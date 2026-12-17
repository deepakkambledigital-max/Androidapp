import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:superwallkit_flutter/superwallkit_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../services/auth_service.dart';

/// Handles OTP sign-in and keeps users/{uid} in sync with the verified number.
class AuthRepository {
  AuthRepository(this._authService, this._firestore);

  final AuthService _authService;
  final FirebaseFirestore _firestore;

  Stream<User?> get authStateChanges => _authService.authStateChanges;

  Future<UserCredential> signInWithOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = _authService.credential(verificationId, smsCode.trim());
    final result = await _authService.signInWithCredential(credential);
    if (result.user != null) {
      await _upsertUser(result.user!);
      await _identifyInSuperwall(result.user!.uid);
    }
    return result;
  }

  Future<UserCredential> signInWithCredential(PhoneAuthCredential credential) async {
    final result = await _authService.signInWithCredential(credential);
    if (result.user != null) {
      await _upsertUser(result.user!);
      await _identifyInSuperwall(result.user!.uid);
    }
    return result;
  }

  Future<void> _identifyInSuperwall(String uid) async {
    try {
      await Superwall.shared.identify(uid);
    } catch (error) {
      // Superwall identify is best-effort; do not block sign-in.
    }
  }

  /// For the "change mobile number" flow: the new number is verified by OTP first.
  Future<void> changePhoneNumber(PhoneAuthCredential credential) async {
    final user = _authService.currentUser;
    if (user == null) throw StateError('Not signed in');
    await _authService.updatePhoneNumber(credential);
    final refreshed = _authService.currentUser;
    if (refreshed == null) return;
    // Token is refreshed inside updatePhoneNumber, so phoneNumber matches the token.
    await _firestore.collection(AppConstants.colUsers).doc(refreshed.uid).update({
      'phoneNumber': refreshed.phoneNumber,
      'phoneVerified': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _upsertUser(User user) async {
    final ref = _firestore.collection(AppConstants.colUsers).doc(user.uid);
    final snapshot = await ref.get();
    if (!snapshot.exists) {
      await ref.set({
        'uid': user.uid,
        'name': user.displayName ?? '',
        'phoneNumber': user.phoneNumber,
        'phoneVerified': true,
        'profileImage': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
      });
    } else {
      await ref.update({
        'phoneNumber': user.phoneNumber,
        'phoneVerified': true,
        'lastLoginAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    try {
      Superwall.shared.reset();
    } catch (error) {
      // Best-effort.
    }
  }
}
