import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/property_image.dart';
import '../../../data/models/banner_item.dart';
import '../../../state/catalog_providers.dart';
import '../../../state/firebase_providers.dart';

LinearGradient bannerGradient(String theme) {
  switch (theme) {
    case 'royal':
      return const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0F2D57), Color(0xFF153E75), Color(0xFF1D5AA6)]);
    case 'gold':
      return const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF6B4E00), Color(0xFF9A7500), Color(0xFFD4AF37)]);
    case 'emerald':
      return const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF063B2E), Color(0xFF0B5C48), Color(0xFF12805F)]);
    default:
      return const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0A1931), Color(0xFF12305E), Color(0xFF1A4A8A)]);
  }
}

class AdminBannersScreen extends ConsumerWidget {
  const AdminBannersScreen({super.key});

  Future<void> _toggle(BuildContext context, WidgetRef ref, BannerItem banner) async {
    try {
      await ref.read(bannerRepositoryProvider).saveBanner(banner.copyWith(isActive: !banner.isActive));
      showAppSnack(banner.isActive ? 'Banner inactive kela.' : 'Banner active kela.', isSuccess: true);
    } catch (error) {
      showAppSnack(friendlyError(error), isError: true);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, BannerItem banner) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Banner delete kara?',
      message: '"${banner.title}" banner permanently delete hoil aani tyachi image Storage madhun sudhha hatel.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(bannerRepositoryProvider).deleteBanner(banner);
      showAppSnack('Banner delete zala.', isSuccess: true);
    } catch (error) {
      showAppSnack(friendlyError(error), isError: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminBannersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home Banners'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(adminBannersProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/admin/banners/edit'),
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.goldBright,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Banner', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
      ),
      body: async.when(
        loading: () => const SingleChildScrollView(padding: EdgeInsets.only(top: 14), child: ListCardSkeleton(count: 3)),
        error: (error, _) => ErrorState(
          message: 'Banners load zale nahi. Firestore rules aani connection check kara.',
          onRetry: () => ref.invalidate(adminBannersProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.view_carousel_outlined,
              title: 'Aata kunhi custom banner nahi',
              message: 'Admin banner add kelya var app madhe local default banners chi jagha tumche banners disatil.',
              actionLabel: 'Add Banner',
              onAction: () => context.push('/admin/banners/edit'),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(adminBannersProvider);
              try {
                await ref.read(adminBannersProvider.future);
              } catch (_) {}
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final banner = items[index];
                return RepaintBoundary(
                  child: _BannerCard(
                  banner: banner,
                  onEdit: () => context.push('/admin/banners/edit', extra: banner),
                  onToggle: () => _toggle(context, ref, banner),
                  onDelete: () => _delete(context, ref, banner),
                ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.banner, required this.onEdit, required this.onToggle, required this.onDelete});
  final BannerItem banner;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 22,
      padding: const EdgeInsets.all(11),
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 112,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (banner.imageUrl.trim().isNotEmpty)
                    PropertyImage(url: banner.imageUrl)
                  else
                    DecoratedBox(decoration: BoxDecoration(gradient: bannerGradient(banner.theme))),
                  if (banner.imageUrl.trim().isNotEmpty)
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [Color(0xE60A1931), Color(0x660A1931)]),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(banner.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 15, color: Colors.white)),
                        if (banner.subtitle.trim().isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(banner.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, height: 1.4, color: Colors.white.withValues(alpha: 0.78))),
                        ],
                      ],
                    ),
                  ),
                  Positioned(
                    top: 9,
                    right: 9,
                    child: StatusPill(label: banner.isActive ? 'Active' : 'Inactive', color: banner.isActive ? AppColors.success : AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 9),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Action: ${BannerAction.label(banner.actionType)}${banner.actionTarget.trim().isEmpty ? '' : ' → ${banner.actionTarget.trim()}'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 2),
                      Text('Theme: ${banner.theme} · Order: ${banner.sortOrder}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onToggle,
                  style: TextButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 8)),
                  icon: Icon(banner.isActive ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 16),
                  label: Text(banner.isActive ? 'Disable' : 'Enable', style: const TextStyle(fontSize: 11.5)),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  style: TextButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 8)),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit', style: TextStyle(fontSize: 11.5)),
                ),
                IconButton(
                  tooltip: 'Delete banner',
                  onPressed: onDelete,
                  style: IconButton.styleFrom(minimumSize: const Size(36, 36), foregroundColor: AppColors.danger),
                  icon: const Icon(Icons.delete_outline_rounded, size: 19),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
