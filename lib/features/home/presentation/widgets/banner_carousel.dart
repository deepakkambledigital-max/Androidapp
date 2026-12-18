import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/property_image.dart';
import '../../../../data/models/banner_item.dart';

/// Auto-playing promotional banner carousel. Content and images come from the
/// admin-managed `banners` collection; local defaults are used until then.
class BannerCarousel extends StatefulWidget {
  const BannerCarousel({super.key, required this.banners, required this.onTap});
  final List<BannerItem> banners;
  final ValueChanged<BannerItem> onTap;

  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<BannerCarousel> {
  late final PageController _controller = PageController(viewportFraction: 0.92);
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant BannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners.length != widget.banners.length) {
      _index = 0;
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.banners.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = (_index + 1) % widget.banners.length;
      _controller.animateToPage(next, duration: const Duration(milliseconds: 520), curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banners = widget.banners;
    if (banners.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PageView.builder(
            controller: _controller,
            itemCount: banners.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: _BannerCard(banner: banners[i], onTap: () => widget.onTap(banners[i])),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            banners.length,
            (i) => AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              width: i == _index ? 18 : 5,
              height: 5,
              decoration: BoxDecoration(
                color: i == _index ? AppColors.gold : const Color(0xFFCFD6E2),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.banner, required this.onTap});
  final BannerItem banner;
  final VoidCallback onTap;

  LinearGradient _gradient() {
    switch (banner.theme) {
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

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(gradient: _gradient()),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (banner.imageUrl.trim().isNotEmpty) ...[
                  PropertyImage(url: banner.imageUrl),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [Color(0xE60A1931), Color(0x990A1931), Color(0x330A1931)],
                      ),
                    ),
                  ),
                ] else ...[
                  Positioned(
                    right: -34,
                    bottom: -58,
                    child: Container(
                      width: 190,
                      height: 190,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
                        color: AppColors.gold.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 22,
                    bottom: -8,
                    child: Icon(Icons.apartment_rounded, size: 132, color: Colors.white.withValues(alpha: 0.08)),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(color: AppColors.gold.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(30), border: Border.all(color: AppColors.gold.withValues(alpha: 0.35))),
                        child: const Text(
                          'ROHIT PROPERTIES · PMC & PCMC',
                          style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 8.5, letterSpacing: 1.1, color: Color(0xFFFFE27A)),
                        ),
                      ),
                      const SizedBox(height: 9),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.home_rounded, color: Colors.white, size: 20),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              banner.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 20, height: 1.2, color: Colors.white, letterSpacing: -0.2),
                            ),
                          ),
                        ],
                      ),
                      if (banner.subtitle.trim().isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Expanded(
                          child: Text(
                            banner.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11.5, height: 1.45, color: Colors.white.withValues(alpha: 0.76)),
                          ),
                        ),
                      ] else
                        const Spacer(),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                            decoration: BoxDecoration(gradient: AppColors.goldGradient, borderRadius: BorderRadius.circular(30)),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Explore', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 11, color: AppColors.navy)),
                                SizedBox(width: 4),
                                Icon(Icons.arrow_forward_rounded, size: 13, color: AppColors.navy),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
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
