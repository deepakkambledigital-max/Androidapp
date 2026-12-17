import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../utils/formatters.dart';
import '../../data/models/property.dart';
import 'common_widgets.dart';
import 'property_image.dart';

/// Full premium property card used on Home, Search, Favourites and Profile.
class PropertyCard extends StatelessWidget {
  const PropertyCard({
    super.key,
    required this.property,
    required this.onTap,
    required this.onWhatsApp,
    required this.onToggleFavorite,
    required this.isFavorite,
    this.showOwnerLabel = false,
  });

  final Property property;
  final VoidCallback onTap;
  final VoidCallback onWhatsApp;
  final VoidCallback onToggleFavorite;
  final bool isFavorite;
  final bool showOwnerLabel;

  @override
  Widget build(BuildContext context) {
    final p = property;
    return AppCard(
      padding: EdgeInsets.zero,
      radius: 24,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: Stack(
              fit: StackFit.expand,
              children: [
                PropertyImage(url: p.primaryImage),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x55060F1F), Colors.transparent, Color(0x66060F1F)],
                      stops: [0, 0.45, 1],
                    ),
                  ),
                ),
                Positioned(
                  top: 11,
                  left: 11,
                  right: 11,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (p.isFeatured)
                              const _PhotoBadge(label: 'Featured', icon: Icons.star_rounded, gold: true)
                            else
                              _PhotoBadge(label: p.isRent ? 'For Rent' : 'For Sale'),
                            if (p.isVerified) VerifiedBadge(verificationStatus: p.verificationStatus, compact: true),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Semantics(
                        button: true,
                        label: isFavorite ? 'Remove from favourites' : 'Save to favourites',
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.94),
                          shape: const CircleBorder(),
                          elevation: 2,
                          shadowColor: Colors.black26,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: onToggleFavorite,
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Icon(
                                isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                size: 18,
                                color: isFavorite ? const Color(0xFFE0475C) : const Color(0xFF6F7A8C),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (p.images.length > 1)
                  Positioned(
                    right: 11,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: const Color(0x99060F1F), borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.photo_library_outlined, size: 11, color: Colors.white),
                          const SizedBox(width: 4),
                          Text('${p.images.length} photos', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 14, 15, 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        p.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: context.fs(15), height: 1.32, color: AppColors.textPrimary),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatINR(p.price),
                          style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: context.fs(17), color: AppColors.goldDeep, height: 1.2),
                        ),
                        Text(
                          p.isRent ? 'per month' : '${TransactionType.label(p.transactionType)} · ${PropertyType.shortLabel(p.propertyType)}',
                          style: TextStyle(fontSize: context.fs(10), color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        p.displayLocation,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (p.bhk > 0) _InfoChip(icon: Icons.bed_outlined, label: p.bhkLabel),
                    if (p.carpetArea > 0) _InfoChip(icon: Icons.square_foot_rounded, label: '${formatIndianNumber(p.carpetArea)} sq.ft.'),
                    _InfoChip(icon: Icons.home_work_outlined, label: PropertyType.shortLabel(p.propertyType)),
                    _InfoChip(icon: Icons.event_available_outlined, label: p.possessionStatus == PossessionStatus.underConstruction ? 'Under Construction' : 'Ready'),
                    if (showOwnerLabel && !p.isVerified) VerifiedBadge(verificationStatus: p.verificationStatus, compact: true, showOwnerLabel: true),
                  ],
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'View Details',
                        onPressed: onTap,
                        height: 42,
                        fontSize: 12.5,
                        icon: Icons.arrow_forward_rounded,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: AppButton(
                        label: 'WhatsApp',
                        onPressed: onWhatsApp,
                        variant: AppButtonVariant.whatsapp,
                        height: 42,
                        fontSize: 12.5,
                        icon: Icons.chat_bubble_outline_rounded,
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

class _PhotoBadge extends StatelessWidget {
  const _PhotoBadge({required this.label, this.icon, this.gold = false});
  final String label;
  final IconData? icon;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: gold ? AppColors.gold : const Color(0xB30A1931),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 12, color: gold ? AppColors.navy : Colors.white), const SizedBox(width: 3)],
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              fontSize: 10,
              height: 1.1,
              color: gold ? AppColors.navy : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(color: const Color(0xFFF3F5F9), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFEAEEF4))),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: const Color(0xFF758195)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: Color(0xFF3D4A60), height: 1.1)),
        ],
      ),
    );
  }
}

/// Compact card for horizontal rails on Home and Similar Properties.
class CompactPropertyCard extends StatelessWidget {
  const CompactPropertyCard({
    super.key,
    required this.property,
    required this.onTap,
    this.width = 228,
    this.imageHeight = 122,
  });

  final Property property;
  final VoidCallback onTap;
  final double width;
  final double imageHeight;

  @override
  Widget build(BuildContext context) {
    final p = property;
    return SizedBox(
      width: width,
      child: AppCard(
        padding: EdgeInsets.zero,
        radius: 20,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: imageHeight,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PropertyImage(url: p.primaryImage),
                  if (p.isFeatured)
                    const Positioned(
                      top: 9,
                      left: 9,
                      child: _PhotoBadge(label: 'Featured', icon: Icons.star_rounded, gold: true),
                    ),
                  if (p.isVerified)
                    Positioned(
                      top: 9,
                      right: 9,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.verified_rounded, size: 14, color: AppColors.goldDeep),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 10, 11, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 12.5, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 12, color: AppColors.textSecondary),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          p.displayLocation,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    p.priceLabel,
                    style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 14.5, color: AppColors.goldDeep),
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
