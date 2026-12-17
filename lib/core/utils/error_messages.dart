import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

/// Converts technical Firebase errors into clear messages for customers/admin.
String friendlyError(Object error) {
  if (error is FirebaseFunctionsException) {
    switch (error.code) {
      case 'unauthenticated':
        return 'Tumcha session expire zala aahe. Punha mobile OTP madun login kara.';
      case 'permission-denied':
        return 'Tumhala he action karne chi permission nahi aahe.';
      case 'failed-precondition':
        return error.message ?? 'He action aata possible nahi aahe. App Check aani Firebase setup check kara.';
      case 'invalid-argument':
        return error.message ?? 'Kahi details chook aahet. Form check kara.';
      case 'not-found':
        return 'Record nahi mila. Page refresh kara.';
      case 'already-exists':
        return 'He record pehle madun exist karto.';
      case 'resource-exhausted':
        return 'Aata khup requests zali aahet. Thodi der nantar try kara.';
      case 'unavailable':
        return 'Server madun connection nahi bana. Internet check karun dobara try kara.';
      case 'deadline-exceeded':
        return 'Request madhe khup time laga. Punha try kara.';
      default:
        return error.message?.trim().isNotEmpty == true
            ? error.message!.replaceFirst('internal', 'Server error:').trim()
            : 'Server var kahi problem aayi. Thodi der nantar try kara.';
    }
  }
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-verification-code':
        return 'OTP chook aahe. SMS madhe aaya 6-digit code dobara check kara.';
      case 'session-expired':
      case 'code-expired':
        return 'OTP expire zala aahe. Nava OTP pathva.';
      case 'too-many-requests':
      case 'quota-exceeded':
        return 'Khup jasta OTP attempts zale. Kahi der nantar try kara.';
      case 'invalid-phone-number':
        return 'Mobile number barobar nahi aahe. Country code aani number check kara.';
      case 'network-request-failed':
        return 'Internet connection nahi aahe. Network check karun dobara try kara.';
      case 'app-not-authorized':
      case 'missing-client-identifier':
      case 'invalid-app-credential':
        return 'Phone login aata configure nahi zala. Firebase SHA key aani Phone Auth setup check kara.';
      case 'captcha-check-failed':
      case 'missing-verification-code':
      case 'invalid-verification-id':
        return 'Verification session valid nahi aahe. Nava OTP pathva.';
      case 'credential-already-in-use':
        return 'He mobile number pehle madun kisi aani account madun juda aahe.';
      case 'requires-recent-login':
        return 'Security sathi dobara login kara, punha number change kara.';
      case 'user-disabled':
        return 'He account disable kar diya gela aahe. Rohit madun contact kara.';
      default:
        return error.message?.trim().isNotEmpty == true
            ? error.message!
            : 'Login hou shakla nahi. Punha try kara.';
    }
  }
  if (error is FirebaseException) {
    if (error.code == 'unavailable' || error.code == 'network-request-failed') {
      return 'Internet connection nahi aahe kiva server busy aahe. Punha try kara.';
    }
    if (error.code == 'permission-denied') {
      return 'Permission nahi aahe. Login karun dobara try kara.';
    }
    if (error.code == 'storage/unauthorized') {
      return 'Image upload chi permission nahi mili. Login status check kara.';
    }
    if (error.code == 'storage/canceled') return 'Upload cancel zala.';
    if (error.code == 'object-not-found') return 'Request ki geli file nahi mili.';
    return error.message?.trim().isNotEmpty == true
        ? error.message!
        : 'Firebase request fail zali. Punha try kara.';
  }
  if (error is PlatformException) {
    return error.message?.trim().isNotEmpty == true ? error.message! : 'Kahi chook zala. Punha try kara.';
  }
  final text = error.toString().replaceFirst('Exception: ', '').trim();
  if (text.contains('network') || text.contains('SocketException') || text.contains('Failed host lookup')) {
    return 'Internet connection nahi aahe. Network check karun dobara try kara.';
  }
  return text.isEmpty ? 'Kahi chook zala. Punha try kara.' : text;
}
