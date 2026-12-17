import 'package:flutter/material.dart';

/// Lightweight responsive helpers. Use these instead of hard-coded pixel sizes
/// so layouts adapt to small phones, large phones, tablets and foldables.
extension ResponsiveContext on BuildContext {
  Size get screenSize => MediaQuery.sizeOf(this);

  double get screenWidth => screenSize.width;

  double get screenHeight => screenSize.height;

  /// True when the shortest side is at least 600 dp (tablet / foldable open).
  bool get isTablet => MediaQuery.sizeOf(this).shortestSide >= 600;

  /// True on very small phones (shortest side < 360 dp).
  bool get isSmallPhone => MediaQuery.sizeOf(this).shortestSide < 360;

  /// A scaling factor relative to a 390 dp wide reference phone.
  /// Clamped so text and spacing never become unreadable or oversized.
  double get scaleFactor {
    final w = screenWidth;
    final raw = w / 390.0;
    return raw.clamp(0.85, 1.35);
  }

  /// Scales a design pixel value (dp) by the screen factor.
  double sp(double value) => value * scaleFactor;

  /// Scales a font size, capped to keep readability sane.
  double fs(double value) => (value * scaleFactor).clamp(value * 0.9, value * 1.25);

  /// Horizontal padding that grows a bit on tablets.
  double get horizontalPadding => isTablet ? 24.0 : 16.0;
}

/// Wraps a child in a RepaintBoundary to isolate repaints (useful inside
/// scrolling lists and carousels to reduce frame work).
class Repaint extends StatelessWidget {
  const Repaint({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => RepaintBoundary(child: child);
}