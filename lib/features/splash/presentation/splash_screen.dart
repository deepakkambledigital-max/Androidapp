import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/brand_logo.dart';

/// Branded splash: navy background, animated golden logo lockup and a short
/// loading transition into Home. Native launch screens use the same artwork.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1950), () {
      if (mounted) context.go('/home');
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
    final fade = CurvedAnimation(parent: _controller, curve: const Interval(0, 0.75, curve: Curves.easeOut));
    final scale = Tween<double>(begin: 0.9, end: 1).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.25),
            radius: 1.05,
            colors: [Color(0xFF153E75), Color(0xFF0A1931), Color(0xFF071426)],
            stops: [0, 0.62, 1],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: MediaQuery.sizeOf(context).height * 0.2,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: context.sp(300),
                  height: context.sp(300),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.gold.withValues(alpha: 0.07)),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  FadeTransition(
                    opacity: fade,
                    child: ScaleTransition(
                      scale: scale,
                      child: BrandLockup(
                        markWidth: context.sp(205),
                        slogan: 'तुमच्या स्वप्नांना मिळवा हक्काचा पत्ता',
                      ),
                    ),
                  ),
                  const Spacer(flex: 2),
                  FadeTransition(
                    opacity: fade,
                    child: Column(
                      children: [
                        SizedBox(
                          width: context.sp(150),
                          height: context.sp(3),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              backgroundColor: Colors.white.withValues(alpha: 0.14),
                              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'PUNE · PIMPRI-CHINCHWAD · MAHARASHTRA',
                          style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w500, fontSize: 9.5, letterSpacing: 1.8, color: Colors.white.withValues(alpha: 0.42)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 34),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
