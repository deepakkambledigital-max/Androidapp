import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/property.dart';
import '../data/models/support_models.dart';
import 'firebase_providers.dart';

final allPropertiesAdminProvider = StreamProvider<List<Property>>(
  (ref) => ref.watch(propertyRepositoryProvider).watchAllForAdmin(),
);

final adminStatsProvider = FutureProvider<AdminStats>(
  (ref) => ref.watch(adminRepositoryProvider).fetchStats(),
);
