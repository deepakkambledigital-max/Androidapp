import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/error_messages.dart';
import '../data/models/property_filter.dart';
import '../data/models/support_models.dart';
import 'firebase_providers.dart';

/// Home selected region: null = all, PCMC, PMC.
class HomeRegionNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setRegion(String? region) => state = region;
}

final homeRegionProvider = NotifierProvider<HomeRegionNotifier, String?>(
  HomeRegionNotifier.new,
);

/// Pending search request sent from Home (search box, category cards, banners).
class SearchRequest {
  const SearchRequest({this.query = '', this.preset, this.nonce = 0});
  final String query;
  final String? preset;
  final int nonce;
}

class SearchRequestNotifier extends Notifier<SearchRequest> {
  @override
  SearchRequest build() => const SearchRequest();
  void open({String query = '', String? preset}) {
    state = SearchRequest(query: query.trim(), preset: preset, nonce: state.nonce + 1);
  }
}

final searchRequestProvider = NotifierProvider<SearchRequestNotifier, SearchRequest>(
  SearchRequestNotifier.new,
);

/// Active advanced search filters. Filtering is applied to each paginated page
/// in memory, while sorting and pagination are executed by Firestore.
class SearchFiltersNotifier extends Notifier<PropertyFilter> {
  @override
  PropertyFilter build() => const PropertyFilter();

  void applyRequest(SearchRequest request) {
    state = const PropertyFilter().applyPreset(request.preset).copyWith(query: request.query);
  }

  void setQuery(String query) => state = state.copyWith(query: query);
  void replace(PropertyFilter filter) => state = filter;
  void setSort(PropertySort sort) => state = state.copyWith(sort: sort);
  void clearFilters() => state = state.clearFilters();
}

final searchFiltersProvider = NotifierProvider<SearchFiltersNotifier, PropertyFilter>(
  SearchFiltersNotifier.new,
);

/// Shared pagination logic: Firestore cursor paging, duplicate-free appends and
/// recoverable "load more" errors that keep already loaded items visible.
abstract class PagedPropertiesNotifier extends AsyncNotifier<PagedProperties> {
  DocumentSnapshot<Map<String, dynamic>>? _lastDocument;
  bool _loadingMore = false;

  PropertySort get sort;

  @override
  Future<PagedProperties> build() async {
    _lastDocument = null;
    _loadingMore = false;
    final repo = ref.read(propertyRepositoryProvider);
    final page = await repo.fetchPage(sort: sort);
    _lastDocument = page.lastDocument;
    return PagedProperties(items: page.items, hasMore: page.hasMore);
  }

  Future<void> loadMore() async {
    if (_loadingMore) return;
    final current = state.value;
    if (current == null || !current.hasMore) return;
    _loadingMore = true;
    state = AsyncData(current.copyWith(isLoadingMore: true, clearError: true));
    try {
      final page = await ref.read(propertyRepositoryProvider).fetchPage(
            sort: sort,
            startAfter: _lastDocument,
          );
      final seen = current.items.map((p) => p.id).toSet();
      final merged = [
        ...current.items,
        ...page.items.where((p) => !seen.contains(p.id)),
      ];
      _lastDocument = page.lastDocument ?? _lastDocument;
      state = AsyncData(PagedProperties(items: merged, hasMore: page.hasMore));
    } catch (error) {
      state = AsyncData(
        current.copyWith(isLoadingMore: false, loadMoreError: friendlyError(error)),
      );
    } finally {
      _loadingMore = false;
    }
  }
}

class HomePropertiesNotifier extends PagedPropertiesNotifier {
  @override
  PropertySort get sort => PropertySort.newest;
}

final homePropertiesProvider = AsyncNotifierProvider<HomePropertiesNotifier, PagedProperties>(
  HomePropertiesNotifier.new,
);

class SearchPropertiesNotifier extends PagedPropertiesNotifier {
  @override
  PropertySort get sort => ref.read(searchFiltersProvider).sort;

  @override
  Future<PagedProperties> build() async {
    // Re-run the paginated query when the sort order changes.
    ref.watch(searchFiltersProvider.select((f) => f.sort));
    return super.build();
  }
}

final searchPropertiesProvider = AsyncNotifierProvider<SearchPropertiesNotifier, PagedProperties>(
  SearchPropertiesNotifier.new,
);
