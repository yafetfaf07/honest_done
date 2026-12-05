import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:personal_prod/components/honest_done_logo.dart';

/// Celebratory confetti burst rendered over the page when a user passes a quiz.
///
/// Zero external packages — runs a lightweight 2.4s particle simulation in a
/// [CustomPainter] and ignores pointer events so it never blocks taps.
class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({
    super.key,
    required this.active,
  });

  final bool active;

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _particles = _generateParticles(42);
    if (widget.active) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant ConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _particles = _generateParticles(DateTime.now().millisecondsSinceEpoch);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static List<_Particle> _generateParticles(int seed) {
    final rng = math.Random(seed);
    const palette = [
      HonestDonePalette.amber,
      Color(0xFFFFD166),
      Color(0xFF22C55E),
      Color(0xFF38BDF8),
      Color(0xFFFB7185),
      Colors.white,
    ];
    return List.generate(75, (_) {
      final angle = -math.pi * (0.15 + rng.nextDouble() * 0.7);
      final speed = 260 + rng.nextDouble() * 440;
      return _Particle(
        startX: 0.25 + rng.nextDouble() * 0.5,
        startY: 0.12 + rng.nextDouble() * 0.12,
        vx: math.cos(angle) * speed * (rng.nextBool() ? 1 : -1) * 0.65,
        vy: -140 - rng.nextDouble() * 240,
        size: 6 + rng.nextDouble() * 6,
        spin: (rng.nextDouble() - 0.5) * 14,
        color: palette[rng.nextInt(palette.length)],
        isCircle: rng.nextDouble() < 0.28,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active && !_controller.isAnimating) {
      return const SizedBox.shrink();
    }
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            if (_controller.isDismissed || _controller.isCompleted) {
              return const SizedBox.shrink();
            }
            return CustomPaint(
              painter: _ConfettiPainter(
                particles: _particles,
                progress: _controller.value,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.startX,
    required this.startY,
    required this.vx,
    required this.vy,
    required this.size,
    required this.spin,
    required this.color,
    required this.isCircle,
  });

  final double startX;
  final double startY;
  final double vx;
  final double vy;
  final double size;
  final double spin;
  final Color color;
  final bool isCircle;
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({
    required this.particles,
    required this.progress,
  });

  final List<_Particle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress * 2.4; // seconds
    const gravity = 760.0;
    final fade = progress > 0.72 ? (1.0 - (progress - 0.72) / 0.28) : 1.0;

    for (final p in particles) {
      final x = size.width * p.startX + p.vx * t;
      final y = size.height * p.startY + p.vy * t + 0.5 * gravity * t * t;
      if (y > size.height + 20) continue;

      final paint = Paint()
        ..color = p.color.withValues(alpha: fade.clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * t);
      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size * 0.45, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 0.55,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
