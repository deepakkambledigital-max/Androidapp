import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Vector recreation of the Rohit Properties logo: golden serif "R" with
/// integrated residential towers. Drawn with CustomPainter so it stays sharp
/// at every size and matches the generated launcher/splash assets.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.width = 180, this.monochrome = false});
  final double width;
  final bool monochrome;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Rohit Properties logo',
      image: true,
      child: SizedBox(
        width: width,
        height: width / 1.42,
        child: CustomPaint(painter: _BrandMarkPainter(monochrome: monochrome)),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  _BrandMarkPainter({required this.monochrome});
  final bool monochrome;

  static const _lightStops = [Color(0xFFFFF6C8), Color(0xFFFFD700), Color(0xFFD4AF37), Color(0xFF9C721C)];
  static const _wingStops = [Color(0xFFF9E7A8), Color(0xFFE8C75B), Color(0xFFC19A35), Color(0xFF8A651A)];
  static const _darkStops = [Color(0xFFE9CB65), Color(0xFFCDA632), Color(0xFFA67C1D), Color(0xFF7A5814)];

  @override
  void paint(Canvas canvas, Size size) {
    // Design space: full mark is 590 tall; buildings span x=[R width + 35 .. +475].
    final tp = TextPainter(
      text: const TextSpan(
        text: 'R',
        style: TextStyle(fontFamily: 'PlayfairDisplay', fontSize: 480, fontWeight: FontWeight.w700, height: 1.0),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final gap = tp.width * 0.075;
    final totalW = tp.width + gap + 475;
    const totalH = 610.0;
    final scale = (size.width / totalW) < (size.height / totalH) ? size.width / totalW : size.height / totalH;
    final dx = (size.width - totalW * scale) / 2;
    final dy = (size.height - totalH * scale) / 2;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);

    // Baseline aligned with the plinth.
    final rTop = 610 - tp.height - 18;
    if (monochrome) {
      tp.paint(canvas, Offset(0, rTop));
    } else {
      final rPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, rTop),
          Offset(0, 610),
          const [Color(0xFFFFF4C2), Color(0xFFFFD700), Color(0xFFC99F32)],
          const [0.0, 0.42, 1.0],
        );
      final shaderTp = TextPainter(
        text: TextSpan(
          text: 'R',
          style: TextStyle(
            fontFamily: 'PlayfairDisplay',
            fontSize: 480,
            fontWeight: FontWeight.w700,
            height: 1.0,
            foreground: rPaint,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      shaderTp.paint(canvas, Offset(0, rTop));
    }

    final bx = tp.width + gap;
    const top = 20.0;
    const base = 590.0;

    Paint gold(List<Color> colors, {double darken = 0}) {
      final stops = darken == 0
          ? colors
          : colors.map((c) => Color.lerp(c, Colors.black, darken)!).toList();
      return Paint()
        ..shader = ui.Gradient.linear(
          Offset(bx, top),
          Offset(bx + 400, base),
          stops,
          const [0.0, 0.3, 0.65, 1.0],
        );
    }

    void poly(List<Offset> pts, Paint paint) {
      final path = Path()..moveTo(bx + pts.first.dx, top + pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(bx + p.dx, top + p.dy);
      }
      path.close();
      canvas.drawPath(path, paint);
    }

    // Side wings first, central tower in front.
    poly(const [Offset(0, 255), Offset(138, 198), Offset(138, 575), Offset(0, 575)], gold(_wingStops));
    poly(const [Offset(138, 198), Offset(154, 210), Offset(154, 575), Offset(138, 575)], gold(_darkStops));
    poly(const [Offset(262, 195), Offset(440, 258), Offset(440, 575), Offset(262, 575)], gold(_wingStops, darken: 0.08));
    poly(const [Offset(262, 195), Offset(280, 202), Offset(280, 575), Offset(262, 575)], gold(_darkStops, darken: 0.06));
    poly(const [Offset(132, 575), Offset(132, 128), Offset(204, 82), Offset(204, 575)], gold(_lightStops));
    poly(const [Offset(204, 82), Offset(272, 106), Offset(272, 575), Offset(204, 575)], gold(_darkStops));
    poly(const [Offset(132, 128), Offset(204, 82), Offset(204, 93), Offset(132, 139)], gold(_lightStops));
    poly(const [Offset(-16, 575), Offset(452, 575), Offset(452, 590), Offset(-16, 590)], gold(_darkStops, darken: 0.15));

    if (monochrome) {
      canvas.restore();
      return;
    }

    final windowPaint = Paint()..color = AppColors.navy;
    void win(double x0, double y0, double x1, double y1) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(bx + x0, top + y0, bx + x1, top + y1),
          const Radius.circular(1.2),
        ),
        windowPaint,
      );
    }

    for (final col in [(24.0, 45.0, 288.0), (86.0, 107.0, 270.0)]) {
      for (var row = 0; row < 8; row++) {
        win(col.$1, col.$3 + row * 35.0, col.$2, col.$3 + row * 35.0 + 19);
      }
    }
    for (final col in [(296.0, 318.0, 248.0), (358.0, 380.0, 268.0)]) {
      for (var row = 0; row < 9; row++) {
        win(col.$1, col.$3 + row * 34.0, col.$2, col.$3 + row * 34.0 + 18);
      }
    }
    for (final col in [(148.0, 171.0), (181.0, 195.0)]) {
      for (var row = 0; row < 13; row++) {
        win(col.$1, 142.0 + row * 32.0, col.$2, 142.0 + row * 32.0 + 18);
      }
    }
    for (final col in [(213.0, 232.0), (241.0, 260.0)]) {
      for (var row = 0; row < 13; row++) {
        win(col.$1, 134.0 + row * 32.0, col.$2, 134.0 + row * 32.0 + 18);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) => oldDelegate.monochrome != monochrome;
}

/// Full lockup for navy backgrounds (splash, login): mark + golden wordmark.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.markWidth = 190, this.showSubtitle = true, this.slogan});
  final double markWidth;
  final bool showSubtitle;
  final String? slogan;

  @override
  Widget build(BuildContext context) {
    final titleSize = (markWidth * 0.098).clamp(15.0, 30.0);
    final subSize = (markWidth * 0.048).clamp(9.0, 13.5);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(width: markWidth),
        SizedBox(height: markWidth * 0.035),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => AppColors.goldTextGradient.createShader(bounds),
          child: Text(
            'ROHIT PROPERTIES',
            textAlign: TextAlign.center,
            maxLines: 1,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              fontSize: titleSize,
              letterSpacing: 1.4,
              height: 1.15,
              color: Colors.white,
            ),
          ),
        ),
        if (showSubtitle) ...[
          SizedBox(height: markWidth * 0.035),
          Text(
            'PMC & PCMC',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              fontSize: subSize,
              letterSpacing: subSize * 0.36,
              color: const Color(0xFFE7C766),
              height: 1.2,
            ),
          ),
        ],
        if (slogan != null) ...[
          const SizedBox(height: 10),
          Text(
            slogan!,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.5,
              color: Colors.white.withValues(alpha: 0.72),
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }
}

/// Compact horizontal lockup for headers and app bars.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.onDark = false, this.compact = false, this.showSubtitle = true});
  final bool onDark;
  final bool compact;
  final bool showSubtitle;

  @override
  Widget build(BuildContext context) {
    final markW = compact ? 40.0 : 46.0;
    final titleColor = onDark ? Colors.white : AppColors.navy;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(width: markW),
        SizedBox(width: compact ? 8 : 10),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                  fontSize: compact ? 14.5 : 16.5,
                  letterSpacing: 0.3,
                  color: titleColor,
                ),
                children: const [
                  TextSpan(text: 'ROHIT '),
                  TextSpan(text: 'PROPERTIES', style: TextStyle(color: AppColors.gold)),
                ],
              ),
            ),
            if (showSubtitle)
              Text(
                'PMC & PCMC',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600,
                  fontSize: compact ? 8 : 9,
                  letterSpacing: 2.2,
                  color: onDark ? const Color(0xFFE7C766) : AppColors.goldDeep,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
