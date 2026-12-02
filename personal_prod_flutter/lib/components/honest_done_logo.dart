import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shared brand tokens for Honest Done (70 / 20 / 10):
/// - 70% Warm alabaster / white surfaces
/// - 20% Jet black & warm charcoal ink
/// - 10% Vibrant yellowish-orange (marigold / amber) accent
abstract final class HonestDonePalette {
  static const bg = Color(0xFFFAF8F4);
  static const card = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF3EFE8);
  static const border = Color(0xFFE9E3D8);

  static const black = Color(0xFF111111);
  static const charcoal = Color(0xFF262422);
  static const muted = Color(0xFF6B655E);
  static const faint = Color(0xFF9C958B);
  static const track = Color(0xFFE7E1D6);

  static const amber = Color(0xFFFF9F1C);
  static const amberDeep = Color(0xFFD97706);
  static const amberSoft = Color(0xFFFFF3DC);
  static const amberBorder = Color(0xFFFDE0A8);
}

/// Custom vector mark for Honest Done: a sharp jet-black squircle containing a
/// yellowish-orange precision tracking arc and a bold completion check.
class HonestDoneLogo extends StatelessWidget {
  const HonestDoneLogo({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: HonestDonePalette.black,
        borderRadius: BorderRadius.circular(size * 0.26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26111111),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _HonestDoneMarkPainter(),
      ),
    );
  }
}

class _HonestDoneMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.5, h * 0.5);
    final radius = w * 0.30;

    // Precision tracking ring (open on the top-right where the check exits).
    final ringPaint = Paint()
      ..color = HonestDonePalette.amber
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.105
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi * 0.12,
      math.pi * 1.56,
      false,
      ringPaint,
    );

    // Bold geometric checkmark in crisp white, anchored inside the ring.
    final checkPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.115
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(w * 0.32, h * 0.51)
      ..lineTo(w * 0.46, h * 0.65)
      ..lineTo(w * 0.74, h * 0.33);

    canvas.drawPath(path, checkPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Brand lockup: vector mark + "Honest Done" wordmark.
class HonestDoneBrand extends StatelessWidget {
  const HonestDoneBrand({super.key, this.logoSize = 34, this.fontSize = 18});

  final double logoSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        HonestDoneLogo(size: logoSize),
        const SizedBox(width: 10),
        RichText(
          text: TextSpan(
            style: GoogleFonts.outfit(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: HonestDonePalette.black,
            ),
            children: const [
              TextSpan(text: 'Honest '),
              TextSpan(
                text: 'Done',
                style: TextStyle(color: HonestDonePalette.amberDeep),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tactile press-scale animation wrapper for buttons, nav items, and cards.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.94,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final bool haptic;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null && widget.onLongPress == null
          ? null
          : (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.lightImpact();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.mediumImpact();
              widget.onLongPress!();
            },
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
