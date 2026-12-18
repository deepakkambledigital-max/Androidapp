import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/property_card.dart';
import '../../../data/models/banner_item.dart';
import '../../../data/models/property.dart';
import '../../../data/models/property_filter.dart';
import '../../../data/models/support_models.dart';
import '../../../state/catalog_providers.dart';
import '../../../state/favorites_providers.dart';
import '../../../state/notification_providers.dart';
import '../../../state/property_paging_providers.dart';
import '../../auth/application/auth_actions.dart';
import '../../contact/application/contact_actions.dart';
import 'widgets/banner_carousel.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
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
    if (position.pixels >= position.maxScrollExtent - 520) {
      ref.read(homePropertiesProvider.notifier).loadMore();
    }
  }

  void _openSearch({String query = '', String? preset}) {
    FocusScope.of(context).unfocus();
    ref.read(searchRequestProvider.notifier).open(query: query, preset: preset);
    context.go('/search');
  }

  Future<void> _refresh() async {
    ref.invalidate(homePropertiesProvider);
    ref.invalidate(homeFeaturedProvider);
    ref.invalidate(bannersProvider);
    ref.invalidate(appConfigProvider);
    try {
      await ref.read(homePropertiesProvider.future);
    } catch (_) {}
  }

  Future<void> _handleBanner(BannerItem banner) async {
    switch (banner.actionType) {
      case BannerAction.search:
        _openSearch(preset: banner.actionTarget.trim().isEmpty ? null : banner.actionTarget.trim());
      case BannerAction.redevelopment:
        context.go('/redevelopment');
      case BannerAction.jointVenture:
        context.push('/joint-venture');
      case BannerAction.url:
        final uri = Uri.tryParse(banner.actionTarget.trim());
        if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
          final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
          if (!opened && mounted) showAppSnack('Link khul gela nahi.', isError: true);
        }
      default:
        break;
    }
  }

  Future<void> _selectRegion() async {
    final current = ref.read(homeRegionProvider);
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFFD8DEE8), borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 16),
              Text('Location nivda', style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(color: AppColors.navy)),
              const SizedBox(height: 4),
              Text('Pune (PMC) aani Pimpri-Chinchwad (PCMC) ki properties paha.', style: Theme.of(sheetContext).textTheme.bodySmall),
              const SizedBox(height: 12),
              _RegionTile(label: 'All Pune & PCMC', subtitle: 'Dono shehar ki sagli properties', icon: Icons.public_rounded, selected: current == null, onTap: () => Navigator.pop(sheetContext, 'all')),
              _RegionTile(label: 'PCMC', subtitle: 'Wakad, Hinjewadi, Pimpri, Chinchwad, Ravet…', icon: Icons.apartment_rounded, selected: current == 'PCMC', onTap: () => Navigator.pop(sheetContext, 'PCMC')),
              _RegionTile(label: 'Pune (PMC)', subtitle: 'Baner, Aundh, Kothrud, Hadapsar, Kharadi…', icon: Icons.location_city_rounded, selected: current == 'PMC', onTap: () => Navigator.pop(sheetContext, 'PMC')),
            ],
          ),
        ),
      ),
    );
    if (selected == null) return;
    ref.read(homeRegionProvider.notifier).setRegion(selected == 'all' ? null : selected);
  }

  @override
  Widget build(BuildContext context) {
    final region = ref.watch(homeRegionProvider);
    final pagedAsync = ref.watch(homePropertiesProvider);
    final featuredAsync = ref.watch(homeFeaturedProvider);
    final bannersAsync = ref.watch(bannersProvider);
    final favoriteIds = ref.watch(favoriteIdsProvider);
    final unread = ref.watch(unreadNotificationsCountProvider);
    final paged = pagedAsync.value;
    final allItems = paged?.items ?? const <Property>[];
    final items = allItems.where((p) => region == null || p.region == region).toList();
    final featured = (featuredAsync.value ?? const <Property>[]).where((p) => region == null || p.region == region).toList();
    final newRail = items.take(6).toList();
    final recommended = recommendedFrom(items, limit: 6);
    final regionLabel = region == null ? 'All Pune' : (region == 'PCMC' ? 'PCMC' : 'Pune (PMC)');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _refresh,
        edgeOffset: MediaQuery.paddingOf(context).top + 8,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: AppColors.navyGradient,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
                ),
                padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10, bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        children: [
                          const BrandWordmark(onDark: true, compact: true),
                          const Spacer(),
                          InkWell(
                            borderRadius: BorderRadius.circular(30),
                            onTap: _selectRegion,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white.withValues(alpha: 0.18))),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.location_on_rounded, size: 14, color: AppColors.goldBright),
                                  const SizedBox(width: 4),
                                  Text(regionLabel, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500, fontSize: 11, color: Colors.white)),
                                  const SizedBox(width: 2),
                                  const Icon(Icons.keyboard_arrow_down_rounded, size: 15, color: Colors.white70),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Semantics(
                            button: true,
                            label: unread > 0 ? 'Notifications, $unread unread' : 'Notifications',
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => context.push('/notifications'),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.09), border: Border.all(color: Colors.white.withValues(alpha: 0.18))),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    const Icon(Icons.notifications_none_rounded, size: 20, color: Colors.white),
                                    if (unread > 0)
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: Container(width: 8, height: 8, decoration: BoxDecoration(color: AppColors.goldBright, shape: BoxShape.circle, border: Border.all(color: const Color(0xFF102B55), width: 1.5))),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('PREMIUM PROPERTIES · PMC & PCMC', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 9.5, letterSpacing: 1.6, color: Color(0xFFE7C766))),
                          const SizedBox(height: 7),
                          AppButton(
                            label: 'Call ${AppConstants.contactPhoneNational}',
                            icon: Icons.call_rounded,
                            variant: AppButtonVariant.gold,
                            expanded: false,
                            height: 40,
                            fontSize: 12,
                            onPressed: () async {
                              final tel = Uri(scheme: 'tel', path: AppConstants.contactPhoneNational);
                              if (!await launchUrl(tel, mode: LaunchMode.externalApplication) && context.mounted) {
                                showAppSnack('Dialer khul gela nahi.', isError: true);
                              }
                            },
                          ),
                          const SizedBox(height: 7),
                          const Text(
                            'तुमच्या स्वप्नांना मिळवा हक्काचा पत्ता',
                            style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 22, height: 1.28, color: Colors.white, letterSpacing: -0.2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: const Color(0xFF020816).withValues(alpha: 0.24), blurRadius: 24, offset: const Offset(0, 10))]),
                        child: Row(
                          children: [
                            const SizedBox(width: 14),
                            const Icon(Icons.search_rounded, size: 20, color: AppColors.navy),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                textInputAction: TextInputAction.search,
                                onSubmitted: (value) => _openSearch(query: value),
                                style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.w500),
                                decoration: const InputDecoration(
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                  hintText: 'Search properties by location, area or project...',
                                  hintStyle: TextStyle(fontSize: 12.5, color: Color(0xFF98A1B1), fontWeight: FontWeight.w400),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(7),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(11),
                                onTap: () => _openSearch(query: _searchController.text),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(11)),
                                  child: const Icon(Icons.arrow_forward_rounded, size: 17, color: AppColors.goldBright),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 18)),
            SliverToBoxAdapter(
              child: bannersAsync.when(
                data: (items) => BannerCarousel(banners: items.isEmpty ? BannerItem.defaults : items, onTap: _handleBanner),
                loading: () => const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: SkeletonBox(height: 180, radius: 24)),
                error: (_, __) => BannerCarousel(banners: BannerItem.defaults, onTap: _handleBanner),
              ),
            ),
            SliverToBoxAdapter(
              child: _CategoryStrip(
                onPropertyPreset: (preset) => _openSearch(preset: preset),
                onRedevelopment: () => context.go('/redevelopment'),
                onJointVenture: () => context.push('/joint-venture'),
              ),
            ),
            if (featuredAsync.isLoading)
              const SliverToBoxAdapter(child: _RailSkeleton(title: 'Featured Properties')),
            if (featured.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Featured Properties',
                  subtitle: 'Handpicked homes with verified details',
                  actionLabel: 'View all',
                  onAction: () => _openSearch(),
                ),
              ),
              SliverToBoxAdapter(child: _PropertyRail(items: featured, favoriteIds: favoriteIds)),
            ],
            if (newRail.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'New Listings',
                  subtitle: 'Latest additions across PMC & PCMC',
                  actionLabel: 'View all',
                  onAction: () => _openSearch(),
                ),
              ),
              SliverToBoxAdapter(child: _PropertyRail(items: newRail, favoriteIds: favoriteIds)),
            ],
            if (recommended.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Recommended for You',
                  subtitle: 'Top picks based on completeness and trust signals',
                  actionLabel: 'View all',
                  onAction: () => _openSearch(),
                ),
              ),
              SliverToBoxAdapter(child: _PropertyRail(items: recommended, favoriteIds: favoriteIds)),
            ],
            const SliverToBoxAdapter(
              child: SectionHeader(
                title: 'Recently Added',
                subtitle: 'Real-time listings across PMC & PCMC',
                padding: EdgeInsets.fromLTRB(20, 14, 20, 12),
              ),
            ),
            if (pagedAsync.isLoading && paged == null)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Column(children: [PropertyCardSkeleton(), SizedBox(height: 15), PropertyCardSkeleton()]),
                ),
              )
            else if (pagedAsync.hasError && paged == null)
              SliverToBoxAdapter(
                child: ErrorState(
                  message: 'Properties load hou shakli nahi. Internet aani Firebase setup check kara.',
                  onRetry: () => ref.invalidate(homePropertiesProvider),
                ),
              )
            else if (items.isEmpty)
              SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.home_work_outlined,
                  title: 'Aata kuthlihi property nahi mili',
                  message: region == null
                      ? 'Navi properties add hote hi ithe distil. Pull down karun refresh kara.'
                      : '$regionLabel madhe aata kuthlihi listing nahi aahe. Doosra location nivda kiva aani properties load kara.',
                  actionLabel: (paged?.hasMore ?? false) ? 'Aani Properties Load Kara' : null,
                  onAction: (paged?.hasMore ?? false) ? () => ref.read(homePropertiesProvider.notifier).loadMore() : null,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index.isOdd) return const SizedBox(height: 15);
                      final property = items[index ~/ 2];
                      return RepaintBoundary(
                        child: PropertyCard(
                          property: property,
                          isFavorite: favoriteIds.contains(property.id),
                          onTap: () => context.push('/property/${property.id}'),
                          onWhatsApp: () => propertyEnquiryAction(context, ref, property, whatsapp: true),
                          onToggleFavorite: () => toggleFavoriteAction(context, ref, property),
                        ),
                      );
                    },
                    childCount: items.length * 2 - 1,
                  ),
                ),
              ),
            SliverToBoxAdapter(child: _ListFooter(paged: paged, hasItems: items.isNotEmpty, onLoadMore: () => ref.read(homePropertiesProvider.notifier).loadMore())),
            const SliverToBoxAdapter(child: SizedBox(height: 26)),
          ],
        ),
      ),
    );
  }
}

class _RegionTile extends StatelessWidget {
  const _RegionTile({required this.label, required this.subtitle, required this.icon, required this.selected, required this.onTap});
  final String label;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? const Color(0xFFFFF8E3) : const Color(0xFFF8F9FC),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: selected ? const Color(0xFFF0DDA3) : AppColors.border)),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: selected ? AppColors.gold.withValues(alpha: 0.2) : Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, size: 19, color: selected ? AppColors.goldDeep : AppColors.royal),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.navy)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                if (selected) const Icon(Icons.check_circle_rounded, color: AppColors.goldDeep, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.onPropertyPreset, required this.onRedevelopment, required this.onJointVenture});
  final ValueChanged<String> onPropertyPreset;
  final VoidCallback onRedevelopment;
  final VoidCallback onJointVenture;

  @override
  Widget build(BuildContext context) {
    final items = <(String, IconData, VoidCallback)>[
      ('Buy Property', Icons.home_work_rounded, () => onPropertyPreset('buy')),
      ('Rent Property', Icons.vpn_key_rounded, () => onPropertyPreset('rent')),
      ('Residential Flats', Icons.apartment_rounded, () => onPropertyPreset('flats')),
      ('Commercial Shops', Icons.storefront_rounded, () => onPropertyPreset('shops')),
      ('Office Spaces', Icons.business_center_rounded, () => onPropertyPreset('offices')),
      ('Plots & Land', Icons.landscape_rounded, () => onPropertyPreset('plots')),
      ('Redevelopment', Icons.autorenew_rounded, onRedevelopment),
      ('Joint Venture', Icons.handshake_rounded, onJointVenture),
    ];
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 2),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = items[index];
          return Semantics(
            button: true,
            label: item.$1,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: item.$3,
              child: Container(
                width: 82,
                padding: const EdgeInsets.fromLTRB(5, 10, 5, 9),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border), boxShadow: [BoxShadow(color: AppColors.navy.withValues(alpha: 0.045), blurRadius: 16, offset: const Offset(0, 7))]),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 37,
                      height: 37,
                      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFFFF6DC), Color(0xFFFFEDB5)]), borderRadius: BorderRadius.circular(12)),
                      child: Icon(item.$2, size: 19, color: const Color(0xFF8A6600)),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      item.$1,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 9.5, height: 1.22, color: AppColors.navy),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PropertyRail extends ConsumerWidget {
  const _PropertyRail({required this.items, required this.favoriteIds});
  final List<Property> items;
  final Set<String> favoriteIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 234,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final p = items[index];
          return CompactPropertyCard(
            property: p,
            width: context.isTablet ? 260.0 : 224.0,
            imageHeight: 118,
            onTap: () => context.push('/property/${p.id}'),
          );
        },
      ),
    );
  }
}

class _RailSkeleton extends StatelessWidget {
  const _RailSkeleton({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title, subtitle: 'Loading properties…'),
        SizedBox(
          height: 220,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: 3,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, __) => const SkeletonBox(width: 224, height: 212, radius: 20),
          ),
        ),
      ],
    );
  }
}

class _ListFooter extends StatelessWidget {
  const _ListFooter({required this.paged, required this.hasItems, required this.onLoadMore});
  final PagedProperties? paged;
  final bool hasItems;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (paged == null) return const SizedBox(height: 8);
    if (paged!.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 22),
        child: Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4))),
      );
    }
    if (paged!.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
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
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
        child: AppButton(label: 'Load More Properties', variant: AppButtonVariant.outline, icon: Icons.expand_more_rounded, height: 48, onPressed: onLoadMore),
      );
    }
    if (!hasItems) return const SizedBox(height: 8);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Center(
        child: Text('Tumhi sagle properties pah li aahet.', style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }
}
