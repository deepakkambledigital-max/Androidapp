import 'dart:io';
import 'dart:ui';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:superwallkit_flutter/superwallkit_flutter.dart';

import 'app.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/brand_logo.dart';
import 'state/prefs_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final prefs = await SharedPreferences.getInstance();

  // Set USE_FIREBASE_EMULATOR=true (via --dart-define) to run the app against
  // the local Firebase Emulator Suite instead of a deployed project. This lets
  // OTP sign-in, Firestore and Storage be exercised end to end on a dev machine.
  const useFirebaseEmulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR', defaultValue: false);

  try {
    // Reads android/app/google-services.json through the native Firebase SDK.
    await Firebase.initializeApp();

    if (useFirebaseEmulator) {
      // Emulator host: 10.0.2.2 is the host loopback as seen from an Android
      // emulator; desktop and iOS simulators use localhost directly.
      final host = Platform.isAndroid ? '10.0.2.2' : 'localhost';
      await FirebaseAuth.instance.useAuthEmulator(host, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
      FirebaseStorage.instance.useStorageEmulator(host, 9199);
      FirebaseFunctions.instanceFor(region: 'asia-south1').useFunctionsEmulator(host, 5001);
      debugPrint('Firebase Emulator Suite enabled on $host');
    } else {
      try {
        await FirebaseAppCheck.instance.activate(
          providerAndroid: kDebugMode ? const AndroidDebugProvider() : const AndroidPlayIntegrityProvider(),
        );
      } catch (error) {
        debugPrint('App Check activation failed: $error');
      }
    }

    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    try {
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(prefs.getBool('pref_analytics') ?? false);
    } catch (error) {
      debugPrint('Crashlytics/Analytics setup warning: $error');
    }

    // Superwall: configure once at launch with the Android public API key.
    Superwall.configure('pk_Y7_67LIWUIbT_emFhL2fu');

    runApp(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const RohitPropertiesApp(),
      ),
    );
  } catch (error) {
    runApp(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: FirebaseSetupErrorApp(error: error.toString()),
      ),
    );
  }
}

/// Shown when Firebase cannot start (for example, google-services.json is
/// missing). The app explains the exact fix instead of crashing on launch.
class FirebaseSetupErrorApp extends StatelessWidget {
  const FirebaseSetupErrorApp({super.key, required this.error});
  final String error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rohit Properties',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrandWordmark(),
                const SizedBox(height: 26),
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(color: Color(0xFFFFF6DD), shape: BoxShape.circle),
                  child: const Icon(Icons.build_circle_outlined, size: 32, color: AppColors.goldDeep),
                ),
                const SizedBox(height: 16),
                Text('Firebase setup pahije', style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppColors.navy)),
                const SizedBox(height: 8),
                Text(
                  'App la Firebase configuration sapadli nahi, mhanun login, properties aani notifications chalnaar nahit. Khali dilelya steps follow kara:',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary, height: 1.55),
                ),
                const SizedBox(height: 18),
                const _SetupStep(number: '1', title: 'Firebase project banva', body: 'Firebase Console madhe project banva aani Android app add kara: com.rohitproperty.pcmcpmc'),
                const _SetupStep(number: '2', title: 'google-services.json download kara', body: 'Firebase Console → Project settings → Your apps madhun file download karun android/app/google-services.json ithe theva.'),
                const _SetupStep(number: '3', title: 'Phone Auth aani SHA key add kara', body: 'Authentication madhe Phone sign-in enable kara. Project settings madhe debug aani release SHA-1/SHA-256 add kara.'),
                const _SetupStep(number: '4', title: 'Firestore, Storage, Functions deploy kara', body: 'README madhil commands vaparun rules, indexes aani Cloud Functions deploy kara.'),
                const _SetupStep(number: '5', title: 'App rebuild kara', body: 'Android Studio madhe Stop → Run kara (hot reload puresa nahi). Firebase parat initialize hoil.'),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(color: const Color(0xFFFDECEC), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF6C9C9))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Technical error', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 12.5, color: Color(0xFF991B1B))),
                      const SizedBox(height: 5),
                      SelectableText(error, style: const TextStyle(fontSize: 11.5, color: Color(0xFF991B1B), height: 1.45)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Adhik mahiti sathi project madhil README.md paha.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SetupStep extends StatelessWidget {
  const _SetupStep({required this.number, required this.title, required this.body});
  final String number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
            child: Text(number, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.goldBright)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.navy)),
                const SizedBox(height: 2),
                Text(body, style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
