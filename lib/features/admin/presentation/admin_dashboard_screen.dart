import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../data/models/support_models.dart';
import '../../../state/admin_providers.dart';
import '../../../state/catalog_providers.dart';
import '../../../state/lead_providers.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  void _refreshAll(WidgetRef ref) {
    ref.invalidate(adminStatsProvider);
    ref.invalidate(allPropertiesAdminProvider);
    ref.invalidate(allLeadsProvider);
    ref.invalidate(allListingsProvider);
    ref.invalidate(adminBannersProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminStatsProvider);
    final listingsCount = ref.watch(allListingsProvider).value?.where((l) => l.isPending).length ?? 0;
    final leadsCount = ref.watch(allLeadsProvider).value?.length ?? 0;
    final propertiesCount = ref.watch(allPropertiesAdminProvider).value?.length ?? 0;
    final bannersCount = ref.watch(adminBannersProvider).value?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => _refreshAll(ref),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _refreshAll(ref);
          try {
            await ref.read(adminStatsProvider.future);
          } catch (_) {}
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(gradient: AppColors.navyGradient, borderRadius: BorderRadius.circular(22)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.admin_panel_settings_rounded, size: 19, color: AppColors.goldBright),
                      SizedBox(width: 7),
                      Text('ROHIT PROPERTIES · ADMIN', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 10, letterSpacing: 1.3, color: Color(0xFFFFE27A))),
                    ],
                  ),
                  const SizedBox(height: 9),
                  const Text('Business Dashboard', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 20, color: Colors.white, height: 1.25)),
                  const SizedBox(height: 5),
                  Text(
                    'He panel server-verified admin claim ne protected aahe. Pratyek privileged action Cloud Functions kiva Firestore rules madun check hota aahe.',
                    style: TextStyle(fontSize: 12, height: 1.5, color: Colors.white.withValues(alpha: 0.74)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('Overview', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 15, color: AppColors.navy)),
            const SizedBox(height: 10),
            statsAsync.when(
              loading: () => Wrap(
                spacing: 10,
                runSpacing: 10,
                children: List.generate(6, (_) => const SizedBox(width: 160, child: SkeletonBox(height: 96, radius: 18))),
              ),
              error: (error, _) => AppCard(
                radius: 18,
                child: Column(
                  children: [
                    const Text('Stats load nahi zale. Firestore indexes aani connection check kara.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                    const SizedBox(height: 8),
                    TextButton(onPressed: () => ref.invalidate(adminStatsProvider), child: const Text('Punha Try Kara')),
                  ],
                ),
              ),
              data: (stats) => _StatsGrid(stats: stats),
            ),
            const SizedBox(height: 20),
            Text('Manage', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 15, color: AppColors.navy)),
            const SizedBox(height: 10),
            AppCard(
              radius: 22,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Column(
                children: [
                  _AdminMenuTile(
                    icon: Icons.home_work_rounded,
                    title: 'Properties',
                    subtitle: 'Add, edit, feature kiva delete properties',
                    badge: propertiesCount > 0 ? '$propertiesCount' : null,
                    onTap: () => context.push('/admin/properties'),
                  ),
                  const Divider(height: 1),
                  _AdminMenuTile(
                    icon: Icons.fact_check_rounded,
                    title: 'User Listings',
                    subtitle: 'Approve, reject kiva info request pathva',
                    badge: listingsCount > 0 ? '$listingsCount pending' : null,
                    highlightBadge: listingsCount > 0,
                    onTap: () => context.push('/admin/listings'),
                  ),
                  const Divider(height: 1),
                  _AdminMenuTile(
                    icon: Icons.people_alt_rounded,
                    title: 'Leads & Enquiries',
                    subtitle: 'Status update, notes aani CSV export',
                    badge: leadsCount > 0 ? '$leadsCount' : null,
                    onTap: () => context.push('/admin/leads'),
                  ),
                  const Divider(height: 1),
                  _AdminMenuTile(
                    icon: Icons.view_carousel_rounded,
                    title: 'Home Banners',
                    subtitle: 'Promotional banners manage kara',
                    badge: bannersCount > 0 ? '$bannersCount' : null,
                    onTap: () => context.push('/admin/banners'),
                  ),
                  const Divider(height: 1),
                  _AdminMenuTile(
                    icon: Icons.settings_rounded,
                    title: 'App Settings',
                    subtitle: 'Locations, categories, rates, budget options',
                    onTap: () => context.push('/admin/settings'),
                  ),
                  const Divider(height: 1),
                  _AdminMenuTile(
                    icon: Icons.campaign_rounded,
                    title: 'Broadcast Notification',
                    subtitle: 'Sagle customers la announcement pathva',
                    onTap: () => context.push('/admin/broadcast'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const AppCard(
              radius: 18,
              padding: EdgeInsets.all(13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.security_rounded, size: 18, color: AppColors.goldDeep),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Admin access ID token che `admin: true` custom claim madun aata aahe. Claim fakt Cloud Functions set karti aahet; mhanun app madhe kuthlihi number kiva local flag admin access nahi de shakto.',
                      style: TextStyle(fontSize: 11.5, height: 1.5, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});
  final AdminStats stats;

  @override
  Widget build(BuildContext context) {
    final items = <(String, int, IconData, Color)>[
      ('Active Properties', stats.activeProperties, Icons.home_work_rounded, AppColors.royal),
      ('Pending Listings', stats.pendingListings, Icons.hourglass_bottom_rounded, AppColors.warning),
      ('Total Enquiries', stats.totalEnquiries, Icons.people_alt_rounded, AppColors.navy),
      ('New Leads Today', stats.newLeadsToday, Icons.today_rounded, AppColors.success),
      ('Redevelopment Leads', stats.redevelopmentLeads, Icons.autorenew_rounded, const Color(0xFF0F766E)),
      ('Joint Venture Leads', stats.jointVentureLeads, Icons.handshake_rounded, const Color(0xFF7C3AED)),
      ('Approved Listings', stats.approvedListings, Icons.verified_rounded, AppColors.success),
      ('Rejected Listings', stats.rejectedListings, Icons.cancel_outlined, AppColors.danger),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: items
              .map(
                (item) => SizedBox(
                  width: width,
                  child: AppCard(
                    radius: 18,
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(color: item.$4.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                          child: Icon(item.$3, size: 18, color: item.$4),
                        ),
                        const SizedBox(height: 10),
                        Text('${item.$2}', style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 22, color: AppColors.navy, height: 1.15)),
                        const SizedBox(height: 2),
                        Text(item.$1, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _AdminMenuTile extends StatelessWidget {
  const _AdminMenuTile({required this.icon, required this.title, required this.subtitle, required this.onTap, this.badge, this.highlightBadge = false});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;
  final bool highlightBadge;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: const Color(0xFFFFF6DD), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 20, color: AppColors.goldDeep),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.navy)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                ],
              ),
            ),
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: highlightBadge ? const Color(0xFFFFE4E4) : const Color(0xFFF1F5FB), borderRadius: BorderRadius.circular(20)),
                child: Text(badge!, style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 10.5, color: highlightBadge ? AppColors.danger : AppColors.royal)),
              ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, size: 21, color: Color(0xFF9AA3B2)),
          ],
        ),
      ),
    );
  }
}
