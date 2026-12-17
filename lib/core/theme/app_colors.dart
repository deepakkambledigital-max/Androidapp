import 'package:flutter/material.dart';

/// Rohit Properties brand palette.
class AppColors {
  AppColors._();

  static const navy = Color(0xFF0A1931);
  static const royal = Color(0xFF153E75);
  static const gold = Color(0xFFD4AF37);
  static const goldBright = Color(0xFFFFD700);
  static const goldDeep = Color(0xFFA67C00); // AA-friendly gold for text on white.
  static const background = Color(0xFFF6F7FA);
  static const card = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF172033);
  static const textSecondary = Color(0xFF6B7280);
  static const whatsapp = Color(0xFF25D366);
  static const whatsappDark = Color(0xFF128C4A);
  static const border = Color(0xFFE6EAF1);
  static const inputFill = Color(0xFFF8F9FC);
  static const success = Color(0xFF15803D);
  static const danger = Color(0xFFDC2626);
  static const warning = Color(0xFFB45309);
  static const info = Color(0xFF1D4ED8);

  static const navyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A1931), Color(0xFF102B55), Color(0xFF153E75)],
  );

  static const goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFE27A), Color(0xFFFFD700), Color(0xFFD4AF37)],
  );

  static const goldTextGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFF3BE), Color(0xFFFFD700), Color(0xFFD4AF37)],
  );

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: navy.withValues(alpha: 0.07),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];

  static List<BoxShadow> get buttonShadow => [
        BoxShadow(
          color: navy.withValues(alpha: 0.18),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ];
}
