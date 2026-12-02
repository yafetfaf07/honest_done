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

/// Adaptive Honest Done colors that automatically switch between light
/// (Warm Alabaster + Jet Black + Amber) and dark (Obsidian + Ivory + Amber).
class HonestDoneThemeColors {
  const HonestDoneThemeColors({
    required this.bg,
    required this.card,
    required this.surfaceMuted,
    required this.border,
    required this.ink,
    required this.inkSoft,
    required this.muted,
    required this.faint,
    required this.track,
    required this.amber,
    required this.amberDeep,
    required this.amberSoft,
    required this.amberBorder,
    required this.heroCard,
    required this.heroBorder,
    required this.isDark,
  });

  final Color bg;
  final Color card;
  final Color surfaceMuted;
  final Color border;
  final Color ink;
  final Color inkSoft;
  final Color muted;
  final Color faint;
  final Color track;
  final Color amber;
  final Color amberDeep;
  final Color amberSoft;
  final Color amberBorder;
  final Color heroCard;
  final Color heroBorder;
  final bool isDark;

  static const light = HonestDoneThemeColors(
    bg: HonestDonePalette.bg,
    card: HonestDonePalette.card,
    surfaceMuted: HonestDonePalette.surfaceMuted,
    border: HonestDonePalette.border,
    ink: HonestDonePalette.black,
    inkSoft: HonestDonePalette.charcoal,
    muted: HonestDonePalette.muted,
    faint: HonestDonePalette.faint,
    track: HonestDonePalette.track,
    amber: HonestDonePalette.amber,
    amberDeep: HonestDonePalette.amberDeep,
    amberSoft: HonestDonePalette.amberSoft,
    amberBorder: HonestDonePalette.amberBorder,
    heroCard: HonestDonePalette.black,
    heroBorder: Colors.transparent,
    isDark: false,
  );

  static const dark = HonestDoneThemeColors(
    bg: Color(0xFF0D0D0F),
    card: Color(0xFF18181B),
    surfaceMuted: Color(0xFF232327),
    border: Color(0xFF2E2E33),
    ink: Color(0xFFFAF8F4),
    inkSoft: Color(0xFFE5E0D8),
    muted: Color(0xFFA8A29E),
    faint: Color(0xFF78716C),
    track: Color(0xFF2C2C31),
    amber: Color(0xFFFF9F1C),
    amberDeep: Color(0xFFFFB547),
    amberSoft: Color(0xFF2C210E),
    amberBorder: Color(0xFF5C4115),
    heroCard: Color(0xFF18181B),
    heroBorder: Color(0xFF2E2E33),
    isDark: true,
  );
}

extension HonestDoneThemeContext on BuildContext {
  HonestDoneThemeColors get hd =>
      Theme.of(this).brightness == Brightness.dark
          ? HonestDoneThemeColors.dark
          : HonestDoneThemeColors.light;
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
              color: isDark ? Colors.white : HonestDonePalette.black,
            ),
            children: [
              const TextSpan(text: 'Honest '),
              TextSpan(
                text: 'Done',
                style: TextStyle(
                  color: isDark
                      ? HonestDonePalette.amber
                      : HonestDonePalette.amberDeep,
                ),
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
