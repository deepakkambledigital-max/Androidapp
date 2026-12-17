import 'package:firebase_auth/firebase_auth.dart';

/// Thin wrapper around Firebase Phone Authentication.
class AuthService {
  AuthService(this._auth);

  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> verifyPhone({
    required String phoneE164,
    int? forceResendingToken,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(PhoneAuthCredential credential) onAutoVerified,
    required void Function(FirebaseAuthException error) onFailed,
    required void Function(String verificationId) onTimeout,
  }) {
    return _auth.verifyPhoneNumber(
      phoneNumber: phoneE164,
      timeout: const Duration(seconds: 60),
      forceResendingToken: forceResendingToken,
      verificationCompleted: onAutoVerified,
      verificationFailed: onFailed,
      codeSent: onCodeSent,
      codeAutoRetrievalTimeout: onTimeout,
    );
  }

  PhoneAuthCredential credential(String verificationId, String smsCode) =>
      PhoneAuthProvider.credential(verificationId: verificationId, smsCode: smsCode);

  Future<UserCredential> signInWithCredential(PhoneAuthCredential credential) =>
      _auth.signInWithCredential(credential);

  Future<void> updatePhoneNumber(PhoneAuthCredential credential) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Not signed in');
    await user.updatePhoneNumber(credential);
    await user.getIdToken(true);
  }

  Future<void> signOut() => _auth.signOut();
}
