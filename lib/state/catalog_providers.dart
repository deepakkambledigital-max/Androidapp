import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/app_config.dart';
import '../data/models/banner_item.dart';
import '../data/models/property.dart';
import 'firebase_providers.dart';

/// Dynamic settings with safe defaults while loading or when the doc is absent.
final appConfigProvider = StreamProvider<AppConfig>(
  (ref) => ref.watch(configRepositoryProvider).watchConfig(),
);

final effectiveConfigProvider = Provider<AppConfig>(
  (ref) => ref.watch(appConfigProvider).value ?? const AppConfig(),
);

final bannersProvider = StreamProvider<List<BannerItem>>((ref) async* {
  final dynamic items = await ref.watch(bannerRepositoryProvider).watchActiveBanners().first;
  if (items is List<BannerItem> && items.isNotEmpty) {
    yield items;
  } else {
    yield BannerItem.defaults;
  }
});

final adminBannersProvider = StreamProvider<List<BannerItem>>(
  (ref) => ref.watch(bannerRepositoryProvider).watchAllForAdmin(),
);

final homeFeaturedProvider = StreamProvider<List<Property>>(
  (ref) => ref.watch(propertyRepositoryProvider).watchFeatured(),
);

final propertyDetailProvider = StreamProvider.family<Property?, String>(
  (ref, id) => ref.watch(propertyRepositoryProvider).watchProperty(id),
);

final similarPropertiesProvider = FutureProvider.family<List<Property>, String>((ref, propertyId) async {
  final repo = ref.watch(propertyRepositoryProvider);
  final property = await repo.getProperty(propertyId);
  if (property == null) return const [];
  return repo.fetchSimilar(property);
});
