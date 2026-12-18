import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:rohit_property/data/models/property.dart';
import 'package:rohit_property/data/models/support_models.dart';
import 'package:rohit_property/data/repositories/lead_repository.dart';

/// Smoke test: OTP sign-in against the Firebase Auth emulator, followed by a
/// real Firestore write for a property enquiry.
///
/// Run with the emulator suite up:
///   firebase emulators:start
///   flutter test integration_test/smoke_test.dart \
///     --dart-define=USE_FIREBASE_EMULATOR=true
///
/// On an Android emulator the host loopback is 10.0.2.2; on desktop/iOS it is
/// localhost.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late final String host;

  setUpAll(() async {
    await Firebase.initializeApp();
    host = defaultTargetPlatform == TargetPlatform.android ? '10.0.2.2' : 'localhost';
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
  });

  testWidgets('smoke: OTP sign-in and enquiry submission', (tester) async {
    final auth = FirebaseAuth.instance;
    final firestore = FirebaseFirestore.instance;

    // The Auth emulator auto-verifies any number and calls verificationCompleted
    // with a usable credential, so no SMS code is needed in the test.
    final signedIn = Completer<void>();
    await auth.verifyPhoneNumber(
      phoneNumber: '+919999999999',
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) async {
        await auth.signInWithCredential(credential);
        if (!signedIn.isCompleted) signedIn.complete();
      },
      verificationFailed: (error) {
        if (!signedIn.isCompleted) signedIn.completeError(error);
      },
      codeSent: (verificationId, resendToken) {},
      codeAutoRetrievalTimeout: (verificationId) {},
    );

    await signedIn.future.timeout(const Duration(seconds: 30));
    final user = auth.currentUser;
    expect(user, isNotNull, reason: 'OTP sign-in should produce a user');

    // Mirror what AuthRepository._upsertUser does so the profile doc exists.
    await firestore.collection('users').doc(user!.uid).set(<String, dynamic>{
      'uid': user.uid,
      'name': 'Smoke Test',
      'phoneNumber': user.phoneNumber,
      'phoneVerified': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final appUser = AppUser(
      uid: user.uid,
      name: 'Smoke Test',
      phoneNumber: user.phoneNumber ?? '',
      phoneVerified: true,
    );

    final property = Property(
      id: 'smoke-prop-1',
      title: 'Smoke Property',
      description: 'Smoke test property',
      propertyType: PropertyType.flat,
      category: PropertyCategory.residential,
      transactionType: TransactionType.buy,
      price: 1000000,
      location: 'Test Locality',
      region: 'PCMC',
      address: 'Test Address',
      carpetArea: 500,
    );

    final leadRepo = LeadRepository(firestore);
    final leadId = await leadRepo.createPropertyEnquiry(
      user: appUser,
      property: property,
      message: 'Smoke enquiry',
      whatsappHandoffInitiated: false,
    );

    expect(leadId, isNotEmpty);

    final doc = await firestore.collection('leads').doc(leadId).get();
    expect(doc.exists, isTrue, reason: 'Enquiry lead should be written to Firestore');
    expect(doc.data()?['userId'], user.uid);
    expect(doc.data()?['propertyId'], property.id);

    await auth.signOut();
  });
}