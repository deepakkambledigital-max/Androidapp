import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../state/auth_providers.dart';
import 'widgets/otp_flow.dart';

/// Dedicated login page. The same OTP flow is also available as a bottom sheet
/// whenever a protected action needs verification.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.navyGradient),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                right: -80,
                top: -60,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.gold.withValues(alpha: 0.08)),
                ),
              ),
              SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(context.horizontalPadding, 8, context.horizontalPadding, 28),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: 'Back',
                        onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
                        style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.1), foregroundColor: Colors.white),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                    ),
                    const SizedBox(height: 8),
                    BrandLockup(markWidth: context.sp(170), slogan: 'तुमच्या स्वप्नांना मिळवा हक्काचा पत्ता'),
                    const SizedBox(height: 24),
                    OtpFlow(
                      embedded: true,
                      onSuccess: () {
                        ref.invalidate(adminStatusProvider);
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/home');
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'OTP verification fakt tumche mobile number var control confirm karto. He tumchi legal identity verify nahi karta.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, height: 1.5, color: Colors.white.withValues(alpha: 0.55)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
