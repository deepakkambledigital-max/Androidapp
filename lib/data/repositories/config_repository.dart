import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';
import '../models/app_config.dart';

/// Public app configuration (numbers, localities, categories, rates).
class ConfigRepository {
  ConfigRepository(this._firestore);
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> get _doc =>
      _firestore.collection(AppConstants.colAppSettings).doc(AppConstants.colAppConfig);

  Stream<AppConfig> watchConfig() {
    return _doc.snapshots().map((snap) {
      if (!snap.exists) return const AppConfig();
      return AppConfig.fromMap(snap.data() ?? const {});
    });
  }

  Future<AppConfig> getConfig() async {
    final snap = await _doc.get();
    if (!snap.exists) return const AppConfig();
    return AppConfig.fromMap(snap.data() ?? const {});
  }

  Future<void> saveConfig(AppConfig config) {
    return _doc.set({...config.toMap(), 'updatedAt': FieldValue.serverTimestamp()});
  }
}
