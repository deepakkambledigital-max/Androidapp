import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/property_image.dart';
import '../../../data/models/support_models.dart';
import '../../../state/auth_providers.dart';
import '../../../state/favorites_providers.dart';
import '../../../state/firebase_providers.dart';
import '../../auth/application/auth_actions.dart';

class FavouritesScreen extends ConsumerWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUidProvider);
    final favoritesAsync = ref.watch(favoritesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Saved Properties')),
      body: uid == null
          ? EmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'Login karun favourites paha',
              message: 'Mobile OTP madun verify kara aani tumchi pasand ki properties sagle devices var save rakhein.',
              actionLabel: 'Mobile OTP madun Login',
              onAction: () => openLoginAction(
                context,
                ref,
                reason: 'Tumchi saved properties dekhne sathi mobile verify kara.',
              ),
            )
          : favoritesAsync.when(
              loading: () => const SingleChildScrollView(padding: EdgeInsets.only(top: 16), child: ListCardSkeleton()),
              error: (error, _) => ErrorState(
                message: 'Favourites load hou shakle nahi. Internet connection check karun dobara try kara.',
                onRetry: () => ref.invalidate(favoritesProvider),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.favorite_border_rounded,
                    title: 'Aata kuthlihi saved property nahi',
                    message: 'Property card var heart icon dabakar use ithe save kara. Favourites tumche account sobat cloud var safe rahtat.',
                    actionLabel: 'Properties Paha',
                    onAction: () => context.go('/home'),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(favoritesProvider);
                    try {
                      await ref.read(favoritesProvider.future);
                    } catch (_) {}
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                    itemCount: items.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            '${items.length} saved ${items.length == 1 ? 'property' : 'properties'} · cloud synced',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        );
                      }
                      final fav = items[index - 1];
                      return RepaintBoundary(
                        child: _FavoriteCard(
                        favorite: fav,
                        onTap: () => context.push('/property/${fav.propertyId}'),
                        onRemove: () => _remove(context, ref, uid, fav),
                      ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, String uid, FavoriteProperty fav) async {
    try {
      await ref.read(favoritesRepositoryProvider).removeFavorite(uid, fav.propertyId);
      showAppSnack('Property favourites madun kadhun takli.');
    } catch (error) {
      showAppSnack(friendlyError(error), isError: true);
    }
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({required this.favorite, required this.onTap, required this.onRemove});
  final FavoriteProperty favorite;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isRent = favorite.transactionType == 'rent';
    return AppCard(
      padding: const EdgeInsets.all(10),
      radius: 20,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(width: 96, height: 96, child: PropertyImage(url: favorite.image)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  favorite.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.navy, height: 1.3),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 13, color: AppColors.textSecondary),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(favorite.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${formatINR(favorite.price)}${isRent ? '/month' : ''}',
                  style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 14.5, color: AppColors.goldDeep),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isRent ? 'For Rent' : 'For Sale',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.royal),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Remove ${favorite.title} from favourites',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: onRemove,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFB45309)),
                              SizedBox(width: 3),
                              Text('Remove', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFFB45309))),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
