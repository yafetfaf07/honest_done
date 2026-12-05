import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/state/auth_provider.dart';

enum CoachType { sunny, spark, grind }

class CoachInfo {
  const CoachInfo({
    required this.type,
    required this.id,
    required this.name,
    required this.difficulty,
    required this.pressureLabel,
    required this.tagline,
    required this.badgeColor,
    required this.badgeTextColor,
  });

  final CoachType type;
  final String id;
  final String name;
  final String difficulty;
  final String pressureLabel;
  final String tagline;
  final Color badgeColor;
  final Color badgeTextColor;
}

const List<CoachInfo> kCoaches = [
  CoachInfo(
    type: CoachType.sunny,
    id: 'sunny',
    name: 'Sunny',
    difficulty: 'Easy quizzes',
    pressureLabel: 'Friendly · No pressure',
    tagline: 'Warm, encouraging nudges that build habits without stress.',
    badgeColor: Color(0xFFFFF3DC),
    badgeTextColor: Color(0xFFB45309),
  ),
  CoachInfo(
    type: CoachType.spark,
    id: 'spark',
    name: 'Spark',
    difficulty: 'Medium quizzes',
    pressureLabel: 'Balanced · Steady push',
    tagline: 'Focused accountability that keeps your daily momentum sharp.',
    badgeColor: Color(0xFFFFE4B5),
    badgeTextColor: Color(0xFF9A3412),
  ),
  CoachInfo(
    type: CoachType.grind,
    id: 'grind',
    name: 'Grind',
    difficulty: 'Hard quizzes',
    pressureLabel: 'Strict · Won\'t let you slip',
    tagline: 'Relentless standards. Deep mastery checks with zero shortcuts.',
    badgeColor: Color(0xFF18181B),
    badgeTextColor: Color(0xFFFF9F1C),
  ),
];

CoachInfo coachInfoFromId(String? id) {
  final key = (id ?? '').trim().toLowerCase();
  return kCoaches.firstWhere(
    (c) => c.id == key,
    orElse: () => kCoaches[1], // Spark default
  );
}

/// Duolingo-inspired expressive vector mascot for each Honest Done coach.
class CoachMascot extends StatelessWidget {
  const CoachMascot({
    super.key,
    required this.coachId,
    this.size = 56,
  });

  final String? coachId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final info = coachInfoFromId(coachId);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CoachMascotPainter(info.type),
      ),
    );
  }
}

class _CoachMascotPainter extends CustomPainter {
  _CoachMascotPainter(this.type);
  final CoachType type;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w * 0.5, h * 0.54);
    final r = w * 0.36;

    switch (type) {
      case CoachType.sunny:
        _paintSunny(canvas, w, h, c, r);
      case CoachType.spark:
        _paintSpark(canvas, w, h, c, r);
      case CoachType.grind:
        _paintGrind(canvas, w, h, c, r);
    }
  }

  void _paintSunny(Canvas canvas, double w, double h, Offset c, double r) {
    // Soft sun rays around the face
    final rayPaint = Paint()
      ..color = const Color(0xFFFFB703)
      ..strokeWidth = w * 0.065
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final p1 = Offset(c.dx + math.cos(a) * (r * 1.12), c.dy + math.sin(a) * (r * 1.12));
      final p2 = Offset(c.dx + math.cos(a) * (r * 1.32), c.dy + math.sin(a) * (r * 1.32));
      canvas.drawLine(p1, p2, rayPaint);
    }

    // Warm yellow-amber round body
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFFFCA3A));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = HonestDonePalette.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.04,
    );

    // Rosy cheeks
    final cheek = Paint()..color = const Color(0xFFFF8C42).withValues(alpha: 0.45);
    canvas.drawCircle(Offset(c.dx - r * 0.48, c.dy + r * 0.14), r * 0.17, cheek);
    canvas.drawCircle(Offset(c.dx + r * 0.48, c.dy + r * 0.14), r * 0.17, cheek);

    // Friendly big eyes with sparkle
    final eye = Paint()..color = HonestDonePalette.black;
    final glint = Paint()..color = Colors.white;
    for (final dx in [-r * 0.32, r * 0.32]) {
      final e = Offset(c.dx + dx, c.dy - r * 0.12);
      canvas.drawCircle(e, r * 0.13, eye);
      canvas.drawCircle(Offset(e.dx - r * 0.04, e.dy - r * 0.04), r * 0.045, glint);
    }

    // Happy smile
    final smile = Paint()
      ..color = HonestDonePalette.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(c.dx, c.dy + r * 0.08), width: r * 0.62, height: r * 0.5),
      0.15 * math.pi,
      0.7 * math.pi,
      false,
      smile,
    );
  }

  void _paintSpark(Canvas canvas, double w, double h, Offset c, double r) {
    // Flame / lightning tuft on top
    final tuft = Path()
      ..moveTo(c.dx - r * 0.35, c.dy - r * 0.78)
      ..lineTo(c.dx - r * 0.05, c.dy - r * 1.32)
      ..lineTo(c.dx + r * 0.12, c.dy - r * 0.92)
      ..lineTo(c.dx + r * 0.38, c.dy - r * 1.22)
      ..lineTo(c.dx + r * 0.42, c.dy - r * 0.72)
      ..close();
    canvas.drawPath(tuft, Paint()..color = const Color(0xFFFF6B00));

    // Rounded squircle body in vibrant Honest Done amber
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: r * 2.0, height: r * 1.92),
      Radius.circular(r * 0.62),
    );
    canvas.drawRRect(body, Paint()..color = HonestDonePalette.amber);
    canvas.drawRRect(
      body,
      Paint()
        ..color = HonestDonePalette.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.042,
    );

    // Determined eyes + confident angled brows
    final dark = Paint()..color = HonestDonePalette.black;
    final glint = Paint()..color = Colors.white;
    for (final side in [-1.0, 1.0]) {
      final e = Offset(c.dx + side * r * 0.34, c.dy - r * 0.04);
      canvas.drawCircle(e, r * 0.14, dark);
      canvas.drawCircle(Offset(e.dx + r * 0.04, e.dy - r * 0.04), r * 0.048, glint);

      final brow = Paint()
        ..color = HonestDonePalette.black
        ..strokeWidth = w * 0.048
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(e.dx - side * r * 0.18, e.dy - r * 0.28),
        Offset(e.dx + side * r * 0.16, e.dy - r * 0.2),
        brow,
      );
    }

    // Confident smirk
    final smirk = Paint()
      ..color = HonestDonePalette.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round;
    final mouth = Path()
      ..moveTo(c.dx - r * 0.28, c.dy + r * 0.34)
      ..quadraticBezierTo(c.dx + r * 0.06, c.dy + r * 0.48, c.dx + r * 0.34, c.dy + r * 0.24);
    canvas.drawPath(mouth, smirk);
  }

  void _paintGrind(Canvas canvas, double w, double h, Offset c, double r) {
    // Jet-black armored squircle mascot
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: r * 2.04, height: r * 2.0),
      Radius.circular(r * 0.46),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF141416));
    canvas.drawRRect(
      body,
      Paint()
        ..color = HonestDonePalette.amber
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.05,
    );

    // Amber headband stripe across forehead
    canvas.drawRect(
      Rect.fromLTWH(c.dx - r * 0.96, c.dy - r * 0.62, r * 1.92, r * 0.24),
      Paint()..color = HonestDonePalette.amber,
    );

    // Fierce glowing amber eyes
    final eye = Paint()..color = HonestDonePalette.amber;
    final leftEye = Path()
      ..moveTo(c.dx - r * 0.56, c.dy - r * 0.12)
      ..lineTo(c.dx - r * 0.14, c.dy + r * 0.02)
      ..lineTo(c.dx - r * 0.52, c.dy + r * 0.14)
      ..close();
    final rightEye = Path()
      ..moveTo(c.dx + r * 0.56, c.dy - r * 0.12)
      ..lineTo(c.dx + r * 0.14, c.dy + r * 0.02)
      ..lineTo(c.dx + r * 0.52, c.dy + r * 0.14)
      ..close();
    canvas.drawPath(leftEye, eye);
    canvas.drawPath(rightEye, eye);

    // Straight intense drill-coach mouth bar
    final mouth = Paint()
      ..color = Colors.white
      ..strokeWidth = w * 0.05
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(c.dx - r * 0.32, c.dy + r * 0.44),
      Offset(c.dx + r * 0.32, c.dy + r * 0.44),
      mouth,
    );
  }

  @override
  bool shouldRepaint(_CoachMascotPainter old) => old.type != type;
}

/// Compact pill showing the coach's mascot & name on a goal card.
class CoachBadge extends StatelessWidget {
  const CoachBadge({super.key, required this.coachId});
  final String? coachId;

  @override
  Widget build(BuildContext context) {
    final info = coachInfoFromId(coachId);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: info.badgeColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CoachMascot(coachId: info.id, size: 18),
          const SizedBox(width: 5),
          Text(
            info.name,
            style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: info.badgeTextColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Modal bottom sheet to pick the user's global Honest Done coach.
/// Changes apply only to newly created goals.
class CoachPickerSheet extends StatefulWidget {
  const CoachPickerSheet({super.key});

  static Future<void> show(BuildContext context) {
    final p = context.hd;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const CoachPickerSheet(),
    );
  }

  @override
  State<CoachPickerSheet> createState() => _CoachPickerSheetState();
}

class _CoachPickerSheetState extends State<CoachPickerSheet> {
  String? _savingId;

  Future<void> _select(CoachInfo coach) async {
    if (_savingId != null) return;
    setState(() => _savingId = coach.id);
    final ok = await context.read<AuthProvider>().updateCoach(coach.id);
    if (!mounted) return;
    setState(() => _savingId = null);
    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Coach set to ${coach.name}. New goals will use ${coach.name}\'s quiz difficulty.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final currentId = coachInfoFromId(context.watch<AuthProvider>().user?.coachType).id;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'CHOOSE YOUR COACH',
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: p.amberDeep,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Who is holding you honest?',
              style: GoogleFonts.outfit(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Your coach sets quiz difficulty for newly created goals. Existing goals keep their original coach.',
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: p.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            for (final coach in kCoaches) ...[
              _CoachOptionCard(
                coach: coach,
                selected: coach.id == currentId,
                saving: _savingId == coach.id,
                onTap: () => _select(coach),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _CoachOptionCard extends StatelessWidget {
  const _CoachOptionCard({
    required this.coach,
    required this.selected,
    required this.saving,
    required this.onTap,
  });

  final CoachInfo coach;
  final bool selected;
  final bool saving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return PressScale(
      onTap: onTap,
      pressedScale: 0.98,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? p.amberSoft : p.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? p.amber : p.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            CoachMascot(coachId: coach.id, size: 54),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        coach.name,
                        style: GoogleFonts.outfit(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: coach.badgeColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          coach.difficulty,
                          style: GoogleFonts.outfit(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: coach.badgeTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    coach.pressureLabel,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.amberDeep,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    coach.tagline,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: p.muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (saving)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: p.amberDeep,
                ),
              )
            else
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? p.amberDeep : p.faint,
                size: 22,
              ),
          ],
        ),
      ),
    );
  }
}
