import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/property_card.dart';
import '../../../data/models/app_config.dart';
import '../../../data/models/property.dart';
import '../../../data/models/property_filter.dart';
import '../../../data/models/support_models.dart';
import '../../../state/catalog_providers.dart';
import '../../../state/favorites_providers.dart';
import '../../../state/firebase_providers.dart';
import '../../../state/property_paging_providers.dart';
import '../../auth/application/auth_actions.dart';
import '../../contact/application/contact_actions.dart';
import 'widgets/property_filter_sheet.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  int _lastAppliedNonce = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final request = ref.read(searchRequestProvider);
      if (request.nonce > 0 && request.nonce != _lastAppliedNonce) {
        _applyRequest(request);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 480) {
      ref.read(searchPropertiesProvider.notifier).loadMore();
    }
  }

  void _applyRequest(SearchRequest request) {
    _lastAppliedNonce = request.nonce;
    ref.read(searchFiltersProvider.notifier).applyRequest(request);
    _searchController.text = request.query;
    _searchController.selection = TextSelection.collapsed(offset: request.query.length);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  Future<void> _refresh() async {
    ref.invalidate(searchPropertiesProvider);
    try {
      await ref.read(searchPropertiesProvider.future);
    } catch (_) {}
  }

  Future<void> _openFilter(PropertyFilter current, AppConfig config) async {
    final updated = await showFilterSheet(context, current: current, config: config);
    if (updated == null || !mounted) return;
    ref.read(searchFiltersProvider.notifier).replace(updated);
    ref.read(analyticsServiceProvider).logSearch(
          hasQuery: updated.query.trim().isNotEmpty,
          filterCount: updated.activeFilterCount,
        );
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  Future<void> _openSort(PropertyFilter current) async {
    final selected = await showModalBottomSheet<PropertySort>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFFD8DEE8), borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 16),
              Text('Sort by', style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(color: AppColors.navy)),
              const SizedBox(height: 8),
              ...PropertySort.values.map((sort) {
                final active = sort == current.sort;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onTap: () => Navigator.pop(sheetContext, sort),
                  leading: Icon(active ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: active ? AppColors.goldDeep : AppColors.textSecondary),
                  title: Text(sort.label, style: TextStyle(fontFamily: 'Poppins', fontWeight: active ? FontWeight.w600 : FontWeight.w500, fontSize: 14, color: AppColors.navy)),
                );
              }),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    ref.read(searchFiltersProvider.notifier).setSort(selected);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  void _toggleTransaction(String value) {
    final notifier = ref.read(searchFiltersProvider.notifier);
    final current = ref.read(searchFiltersProvider);
    notifier.replace(current.copyWith(transactionType: current.transactionType == value ? null : value));
  }

  void _toggleType(String type, String category) {
    final notifier = ref.read(searchFiltersProvider.notifier);
    final current = ref.read(searchFiltersProvider);
    if (current.propertyType == type) {
      notifier.replace(current.copyWith(propertyType: null, category: null));
    } else {
      notifier.replace(current.copyWith(propertyType: type, category: category));
    }
  }

  void _clearAll() {
    ref.read(searchFiltersProvider.notifier).clearFilters();
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SearchRequest>(searchRequestProvider, (previous, next) {
      if (next.nonce != _lastAppliedNonce) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _applyRequest(next);
        });
      }
    });

    final filters = ref.watch(searchFiltersProvider);
    final pagedAsync = ref.watch(searchPropertiesProvider);
    final config = ref.watch(effectiveConfigProvider);
    final favoriteIds = ref.watch(favoriteIdsProvider);
    final paged = pagedAsync.value;
    final results = paged == null ? const <Property>[] : applyPropertyFilter(paged.items, filters);
    final activeChips = _activeChips(filters, config);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: AppColors.navy.withValues(alpha: 0.05), blurRadius: 18, offset: const Offset(0, 6))],
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Search Properties', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 21, color: AppColors.navy)),
                              const SizedBox(height: 2),
                              Text('PMC & PCMC ki verified listings ekach thikani', style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 48,
                            decoration: BoxDecoration(color: AppColors.inputFill, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                            child: Row(
                              children: [
                                const SizedBox(width: 12),
                                const Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    textInputAction: TextInputAction.search,
                                    onChanged: (value) => ref.read(searchFiltersProvider.notifier).setQuery(value),
                                    style: const TextStyle(fontFamily: 'Inter', fontSize: 13.5, color: AppColors.textPrimary, fontWeight: FontWeight.w500),
                                    decoration: const InputDecoration(
                                      filled: false,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                      hintText: 'Locality, project kiva property type...',
                                      hintStyle: TextStyle(fontSize: 12.5, color: Color(0xFF98A1B1), fontWeight: FontWeight.w400),
                                    ),
                                  ),
                                ),
                                if (filters.query.isNotEmpty)
                                  IconButton(
                                    tooltip: 'Clear search',
                                    onPressed: () {
                                      _searchController.clear();
                                      ref.read(searchFiltersProvider.notifier).setQuery('');
                                    },
                                    icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary),
                                  )
                                else
                                  const SizedBox(width: 8),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Semantics(
                          button: true,
                          label: 'Open filters',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _openFilter(filters, config),
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(14), boxShadow: AppColors.buttonShadow),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  const Icon(Icons.tune_rounded, color: Colors.white, size: 21),
                                  if (filters.activeFilterCount > 0)
                                    Positioned(
                                      top: 6,
                                      right: 6,
                                      child: Container(
                                        constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                                        padding: const EdgeInsets.symmetric(horizontal: 4),
                                        decoration: BoxDecoration(color: AppColors.goldBright, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.navy, width: 1.5)),
                                        alignment: Alignment.center,
                                        child: Text('${filters.activeFilterCount}', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppColors.navy, height: 1.1)),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    SizedBox(
                      height: 34,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _QuickChip(label: 'Buy', selected: filters.transactionType == TransactionType.buy, onTap: () => _toggleTransaction(TransactionType.buy)),
                          _QuickChip(label: 'Rent', selected: filters.transactionType == TransactionType.rent, onTap: () => _toggleTransaction(TransactionType.rent)),
                          _QuickChip(label: 'Flats', selected: filters.propertyType == PropertyType.flat, onTap: () => _toggleType(PropertyType.flat, PropertyCategory.residential)),
                          _QuickChip(label: 'Shops', selected: filters.propertyType == PropertyType.shop, onTap: () => _toggleType(PropertyType.shop, PropertyCategory.commercial)),
                          _QuickChip(label: 'Offices', selected: filters.propertyType == PropertyType.office, onTap: () => _toggleType(PropertyType.office, PropertyCategory.commercial)),
                          _QuickChip(label: 'Plots', selected: filters.propertyType == PropertyType.plot, onTap: () => _toggleType(PropertyType.plot, PropertyCategory.plot)),
                          _QuickChip(
                            label: 'Verified',
                            icon: Icons.verified_rounded,
                            selected: filters.verifiedOnly,
                            onTap: () => ref.read(searchFiltersProvider.notifier).replace(filters.copyWith(verifiedOnly: !filters.verifiedOnly)),
                          ),
                          _QuickChip(
                            label: 'Ready',
                            selected: filters.possessionStatus == PossessionStatus.ready,
                            onTap: () => ref.read(searchFiltersProvider.notifier).replace(filters.copyWith(possessionStatus: filters.possessionStatus == PossessionStatus.ready ? null : PossessionStatus.ready)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 10, 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    paged == null
                        ? 'Properties load hot aahet…'
                        : '${results.length}${paged.hasMore ? '+' : ''} matching ${results.length == 1 ? 'property' : 'properties'}',
                    style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 12.5, color: AppColors.navy),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _openSort(filters),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(40, 36)),
                  icon: const Icon(Icons.swap_vert_rounded, size: 17, color: AppColors.royal),
                  label: Text(filters.sort.label, style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.royal)),
                ),
              ],
            ),
          ),
          if (activeChips.isNotEmpty)
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  ...activeChips.map(
                    (chip) => Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: InputChip(
                        label: Text(chip.$1),
                        onDeleted: chip.$2,
                        deleteIconColor: AppColors.goldDeep,
                        backgroundColor: const Color(0xFFFFF8E3),
                        side: const BorderSide(color: Color(0xFFF0DDA3)),
                        labelStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 11.5, color: Color(0xFF6B5200)),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                      ),
                    ),
                  ),
                  ActionChip(
                    label: const Text('Clear all'),
                    onPressed: _clearAll,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.border),
                    labelStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 11.5, color: AppColors.royal),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: _buildResults(
                context,
                pagedAsync: pagedAsync,
                paged: paged,
                results: results,
                filters: filters,
                favoriteIds: favoriteIds,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(
    BuildContext context, {
    required AsyncValue<PagedProperties> pagedAsync,
    required PagedProperties? paged,
    required List<Property> results,
    required PropertyFilter filters,
    required Set<String> favoriteIds,
  }) {
    if (pagedAsync.isLoading && paged == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: const [PropertyCardSkeleton(), SizedBox(height: 15), PropertyCardSkeleton()],
      );
    }
    if (pagedAsync.hasError && paged == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 420,
            child: ErrorState(
              message: 'Search results load hou shakle nahi. Internet connection check karun dobara try kara.',
              onRetry: () => ref.invalidate(searchPropertiesProvider),
            ),
          ),
        ],
      );
    }
    if (results.isEmpty) {
      final hasMore = paged?.hasMore ?? false;
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 420,
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Kuthlihi matching property nahi mili',
              message: hasMore
                  ? 'Aani properties load karun paha, kiva kahi filters hata kar search kara.'
                  : 'Filters thode badalun punha try kara. Navi properties add hote hi ithe distil.',
              actionLabel: hasMore ? 'Aani Properties Load Kara' : 'Filters Clear Kara',
              onAction: hasMore
                  ? () => ref.read(searchPropertiesProvider.notifier).loadMore()
                  : _clearAll,
            ),
          ),
        ],
      );
    }
    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      itemCount: results.length + 1,
      itemBuilder: (context, index) {
        if (index == results.length) {
          return _SearchFooter(
            paged: paged,
            onLoadMore: () => ref.read(searchPropertiesProvider.notifier).loadMore(),
          );
        }
        final property = results[index];
        return RepaintBoundary(
          child: Padding(
          padding: const EdgeInsets.only(bottom: 15),
          child: PropertyCard(
            property: property,
            isFavorite: favoriteIds.contains(property.id),
            onTap: () => context.push('/property/${property.id}'),
            onWhatsApp: () => propertyEnquiryAction(context, ref, property, whatsapp: true),
            onToggleFavorite: () => toggleFavoriteAction(context, ref, property),
          ),
        ),
        );
      },
    );
  }

  List<(String, VoidCallback)> _activeChips(PropertyFilter f, AppConfig config) {
    final notifier = ref.read(searchFiltersProvider.notifier);
    final chips = <(String, VoidCallback)>[];
    if (f.transactionType != null) {
      chips.add(('${TransactionType.label(f.transactionType!)} only', () => notifier.replace(f.copyWith(transactionType: null))));
    }
    if (f.category != null) {
      chips.add((config.categoryLabel(f.category!), () => notifier.replace(f.copyWith(category: null, propertyType: null))));
    }
    if (f.propertyType != null) {
      chips.add((PropertyType.shortLabel(f.propertyType!), () => notifier.replace(f.copyWith(propertyType: null))));
    }
    if (f.location != null) {
      chips.add((f.location!, () => notifier.replace(f.copyWith(location: null))));
    }
    if (f.minPrice != null || f.maxPrice != null) {
      final label = f.minPrice != null && f.maxPrice != null
          ? '${formatCompactINR(f.minPrice)} – ${formatCompactINR(f.maxPrice)}'
          : (f.maxPrice != null ? 'Under ${formatCompactINR(f.maxPrice)}' : 'Above ${formatCompactINR(f.minPrice)}');
      chips.add((label, () => notifier.replace(f.copyWith(minPrice: null, maxPrice: null))));
    }
    if (f.bhk != null) {
      chips.add(('${f.bhk} BHK', () => notifier.replace(f.copyWith(bhk: null))));
    }
    if (f.minArea != null || f.maxArea != null) {
      final label = f.minArea != null && f.maxArea != null
          ? '${formatIndianNumber(f.minArea)}–${formatIndianNumber(f.maxArea)} sq.ft.'
          : (f.minArea != null ? '${formatIndianNumber(f.minArea)}+ sq.ft.' : 'Up to ${formatIndianNumber(f.maxArea)} sq.ft.');
      chips.add((label, () => notifier.replace(f.copyWith(minArea: null, maxArea: null))));
    }
    if (f.furnishing != null) {
      chips.add((Furnishing.label(f.furnishing!), () => notifier.replace(f.copyWith(furnishing: null))));
    }
    if (f.parkingAvailable != null) {
      chips.add((f.parkingAvailable! ? 'Parking Available' : 'No Parking', () => notifier.replace(f.copyWith(parkingAvailable: null))));
    }
    if (f.possessionStatus != null) {
      chips.add((PossessionStatus.label(f.possessionStatus!), () => notifier.replace(f.copyWith(possessionStatus: null))));
    }
    if (f.verifiedOnly) {
      chips.add(('Verified only', () => notifier.replace(f.copyWith(verifiedOnly: false))));
    }
    return chips;
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: selected ? AppColors.navy : const Color(0xFFF8F9FC),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: selected ? AppColors.navy : AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 13, color: selected ? AppColors.goldBright : AppColors.textSecondary),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                    color: selected ? Colors.white : const Color(0xFF3D4A60),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchFooter extends StatelessWidget {
  const _SearchFooter({required this.paged, required this.onLoadMore});
  final PagedProperties? paged;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (paged == null) return const SizedBox.shrink();
    if (paged!.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4))),
      );
    }
    if (paged!.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: Column(
          children: [
            Text(paged!.loadMoreError!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.danger)),
            const SizedBox(height: 8),
            AppButton(label: 'Punha Try Kara', variant: AppButtonVariant.outline, expanded: false, height: 44, icon: Icons.refresh_rounded, onPressed: onLoadMore),
          ],
        ),
      );
    }
    if (paged!.hasMore) {
      return Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: AppButton(label: 'Load More Properties', variant: AppButtonVariant.outline, icon: Icons.expand_more_rounded, height: 48, onPressed: onLoadMore),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Center(child: Text('Tumhi sagle matching properties pah li aahet.', style: Theme.of(context).textTheme.bodySmall)),
    );
  }
}
