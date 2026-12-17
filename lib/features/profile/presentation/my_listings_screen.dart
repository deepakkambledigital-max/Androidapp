import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/property_image.dart';
import '../../../data/models/user_listing.dart';
import '../../../state/auth_providers.dart';
import '../../../state/lead_providers.dart';
import '../../auth/application/auth_actions.dart';

class MyListingsScreen extends ConsumerWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUidProvider);
    final listingsAsync = ref.watch(myListingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Listings')),
      body: uid == null
          ? EmptyState(
              icon: Icons.home_work_outlined,
              title: 'Login karun listings paha',
              message: 'Tumchi submitted properties cha review status dekhne sathi mobile OTP madun login kara.',
              actionLabel: 'Mobile OTP madun Login',
              onAction: () => openLoginAction(context, ref, reason: 'Tumchi listings cha status dekhne sathi mobile verify kara.'),
            )
          : listingsAsync.when(
              loading: () => const SingleChildScrollView(padding: EdgeInsets.only(top: 16), child: ListCardSkeleton(count: 3)),
              error: (error, _) => ErrorState(
                message: 'Listings load hou shakli nahi. Internet connection check karun dobara try kara.',
                onRetry: () => ref.invalidate(myListingsProvider),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.add_home_outlined,
                    title: 'Aata kuthlihi listing submit nahi ki',
                    message: 'Tumchi property FREE list kara. Admin review nantar to app var publish hoil aani tumhala notification milel.',
                    actionLabel: 'List Property',
                    onAction: () => context.go('/list-property'),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(myListingsProvider);
                    try {
                      await ref.read(myListingsProvider.future);
                    } catch (_) {}
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => RepaintBoundary(child: _ListingCard(listing: items[index])),
                  ),
                );
              },
            ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({required this.listing});
  final UserListing listing;

  @override
  Widget build(BuildContext context) {
    final p = listing.propertyDetails;
    final image = listing.images.isNotEmpty ? listing.images.first : p.primaryImage;
    final color = _statusColor(listing.status);
    return AppCard(
      radius: 20,
      padding: const EdgeInsets.all(12),
      onTap: listing.approvedPropertyId.isNotEmpty ? () => context.push('/property/${listing.approvedPropertyId}') : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(width: 84, height: 84, child: PropertyImage(url: image)),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            p.title.isEmpty ? 'Untitled Property' : p.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.navy, height: 1.3),
                          ),
                        ),
                        const SizedBox(width: 6),
                        StatusPill(label: listing.statusLabel, color: color),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(p.displayLocation, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                    const SizedBox(height: 5),
                    Text(p.priceLabel, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.goldDeep)),
                    const SizedBox(height: 3),
                    Text('${listing.displayId} · ${formatDate(listing.createdAt)}', style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
          if (listing.isRejected && listing.rejectionReason.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            _NoteBox(
              icon: Icons.error_outline_rounded,
              color: AppColors.danger,
              background: const Color(0xFFFDECEC),
              text: 'Reason: ${listing.rejectionReason.trim()}',
            ),
          ],
          if (listing.needsInfo && listing.adminNotes.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            _NoteBox(
              icon: Icons.info_outline_rounded,
              color: AppColors.info,
              background: const Color(0xFFEAF1FF),
              text: 'Admin note: ${listing.adminNotes.trim()}',
            ),
          ],
          if (listing.isPending) ...[
            const SizedBox(height: 10),
            const Text(
              'Admin review pending aahe. Approve hone var tumhala notification milel.',
              style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.4),
            ),
          ],
          if (listing.isApproved) ...[
            const SizedBox(height: 10),
            const Row(
              children: [
                Icon(Icons.check_circle_rounded, size: 15, color: AppColors.success),
                SizedBox(width: 5),
                Expanded(child: Text('Approved aani app var live. Tap karun property paha.', style: TextStyle(fontSize: 11.5, color: AppColors.success, fontWeight: FontWeight.w500))),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static Color _statusColor(String status) {
    switch (status) {
      case ListingStatus.approved:
        return AppColors.success;
      case ListingStatus.rejected:
        return AppColors.danger;
      case ListingStatus.needsInfo:
        return AppColors.info;
      default:
        return AppColors.warning;
    }
  }
}

class _NoteBox extends StatelessWidget {
  const _NoteBox({required this.icon, required this.color, required this.background, required this.text});
  final IconData icon;
  final Color color;
  final Color background;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(10)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: color, height: 1.45, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}
