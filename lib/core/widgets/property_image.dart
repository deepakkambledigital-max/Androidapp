import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Cached, lazily loaded property photo with a branded placeholder and a
/// graceful error state for slow or missing networks.
class PropertyImage extends StatelessWidget {
  const PropertyImage({super.key, required this.url, this.fit = BoxFit.cover, this.width, this.height});
  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    if (url.trim().isEmpty) return _placeholder();
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      width: width,
      height: height,
      fadeInDuration: const Duration(milliseconds: 220),
      fadeOutDuration: const Duration(milliseconds: 120),
      placeholder: (context, url) => _placeholder(loading: true),
      errorWidget: (context, url, error) => _placeholder(),
    );
  }

  Widget _placeholder({bool loading = false}) {
    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF153E75), Color(0xFF0A1931)],
        ),
      ),
      child: Center(
        child: loading
            ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white.withValues(alpha: 0.7)))
            : Icon(Icons.apartment_rounded, size: 42, color: AppColors.gold.withValues(alpha: 0.8)),
      ),
    );
  }
}
