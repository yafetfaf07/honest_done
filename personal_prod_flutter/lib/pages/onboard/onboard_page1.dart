import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/l10n/app_strings.dart';

TextStyle _t(double size, FontWeight w, Color c, {double? h, double? ls}) =>
    GoogleFonts.outfit(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
      letterSpacing: ls,
    );

/// Animated 3-step Honest Done onboarding walkthrough.
///
/// Shown on first visit and after signing out. Completing or skipping hands
/// control back to [AuthGate] via [onGetStarted], which reveals the login screen.
class FirstPage extends StatefulWidget {
  const FirstPage({super.key, required this.onGetStarted});

  final VoidCallback onGetStarted;

  @override
  State<FirstPage> createState() => _FirstPageState();
}

class _FirstPageState extends State<FirstPage> {
  final PageController _controller = PageController();
  int _page = 0;

  static const _slides = <_SlideCopy>[
    _SlideCopy(
      eyebrow: 'STEP 1 · PLAN',
      title: 'Turn goals into a\nmoving daily plan',
      body:
          'Create a goal, attach your PDF or DOCX study material, and let Honest Done map out your daily milestones.',
    ),
    _SlideCopy(
      eyebrow: 'STEP 2 · VERIFY',
      title: 'Prove it before you\nmark it done',
      body:
          'Future tasks stay locked until their day. Pass a quick Honest Check quiz to verify you actually finished the work.',
    ),
    _SlideCopy(
      eyebrow: 'STEP 3 · TRACK',
      title: 'Focus deeply & watch\nyour hours grow',
      body:
          'Start a focus session in one tap from the dashboard and track your real focus time and weekly progress.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _advance() {
    if (_page < _slides.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    widget.onGetStarted();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final s = context.s;
    final slides = <_SlideCopy>[
      _SlideCopy(
        eyebrow: s.onboardStep1Eyebrow,
        title: s.onboardStep1Title,
        body: s.onboardStep1Body,
      ),
      _SlideCopy(
        eyebrow: s.onboardStep2Eyebrow,
        title: s.onboardStep2Title,
        body: s.onboardStep2Body,
      ),
      _SlideCopy(
        eyebrow: s.onboardStep3Eyebrow,
        title: s.onboardStep3Title,
        body: s.onboardStep3Body,
      ),
    ];
    final isLast = _page == slides.length - 1;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            children: [
              Row(
                children: [
                  const HonestDoneBrand(logoSize: 30, fontSize: 17),
                  const Spacer(),
                  PressScale(
                    onTap: widget.onGetStarted,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: p.surfaceMuted,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        s.skip,
                        style: _t(12, FontWeight.w700, p.ink),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: slides.length,
                  onPageChanged: (index) => setState(() => _page = index),
                  itemBuilder: (context, index) {
                    final slide = slides[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: p.heroCard,
                                borderRadius: BorderRadius.circular(18),
                                border: p.isDark
                                    ? Border.all(color: p.heroBorder)
                                    : null,
                                boxShadow: p.isDark
                                    ? const []
                                    : const [
                                        BoxShadow(
                                          color: Color(0x26111111),
                                          blurRadius: 18,
                                          offset: Offset(0, 8),
                                        ),
                                      ],
                              ),
                              child: switch (index) {
                                0 => const _MovingPlanAnimation(),
                                1 => const _HonestCheckAnimation(),
                                _ => const _FocusTrackAnimation(),
                              },
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            slide.eyebrow,
                            style: _t(11, FontWeight.w800, p.amberDeep,
                                ls: 1.3),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            slide.title,
                            textAlign: TextAlign.center,
                            style: _t(26, FontWeight.w800, p.ink,
                                h: 1.15, ls: -0.4),
                          ),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              slide.body,
                              textAlign: TextAlign.center,
                              style: _t(14, FontWeight.w400, p.muted, h: 1.5),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              _Dots(active: _page, count: _slides.length),
              const SizedBox(height: 20),
              PressScale(
                onTap: _advance,
                pressedScale: 0.97,
                child: Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    color: p.amber,
                    borderRadius: BorderRadius.circular(10),
                    border: p.isDark
                        ? null
                        : Border.all(
                            color: HonestDonePalette.black,
                            width: 1.4,
                          ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x24111111),
                        blurRadius: 12,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isLast ? s.getStarted : s.next,
                        style: _t(15, FontWeight.w800, HonestDonePalette.black),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 20,
                        color: HonestDonePalette.black,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    s.alreadyHaveAccount,
                    style: _t(13, FontWeight.w500, p.muted),
                  ),
                  PressScale(
                    onTap: widget.onGetStarted,
                    child: Text(
                      s.logIn,
                      style: _t(13, FontWeight.w800, p.amberDeep),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideCopy {
  const _SlideCopy({
    required this.eyebrow,
    required this.title,
    required this.body,
  });

  final String eyebrow;
  final String title;
  final String body;
}

/// Slide 1 animation: a living, moving study plan where milestones glide into
/// place, tasks tick off with amber checks, and the plan progress bar advances.
class _MovingPlanAnimation extends StatefulWidget {
  const _MovingPlanAnimation();

  @override
  State<_MovingPlanAnimation> createState() => _MovingPlanAnimationState();
}

class _MovingPlanAnimationState extends State<_MovingPlanAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const items = <(String day, String label)>[
      ('DAY 1', 'Read chapter & map concepts'),
      ('DAY 2', 'Practice core exercises'),
      ('DAY 3', 'Recall & pass Honest Check'),
    ];

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value;
        // Smooth progress from 0.15 to 1.0 across the loop.
        final planProgress = (0.15 + 0.85 * Curves.easeInOut.transform(t))
            .clamp(0.0, 1.0);
        // Active moving pulse index (0 -> 1 -> 2).
        final activeIdx = (t * 3).floor().clamp(0, 2);

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: HonestDonePalette.amber.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 13,
                        color: HonestDonePalette.amber,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'LIVE PLAN',
                        style: _t(10, FontWeight.w800, HonestDonePalette.amber,
                            ls: 1.0),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  '${(planProgress * 100).round()}%',
                  style: _t(13, FontWeight.w800, Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: planProgress,
                minHeight: 6,
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                valueColor: const AlwaysStoppedAnimation(
                  HonestDonePalette.amber,
                ),
              ),
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < items.length; i++) ...[
              _AnimatedPlanRow(
                day: items[i].$1,
                label: items[i].$2,
                done: i < activeIdx || (i == 2 && t > 0.86),
                active: i == activeIdx,
                slideOffset: i == activeIdx
                    ? math.sin(t * math.pi * 6) * 3.0
                    : 0.0,
              ),
              if (i < items.length - 1) const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}

class _AnimatedPlanRow extends StatelessWidget {
  const _AnimatedPlanRow({
    required this.day,
    required this.label,
    required this.done,
    required this.active,
    required this.slideOffset,
  });

  final String day;
  final String label;
  final bool done;
  final bool active;
  final double slideOffset;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(slideOffset, 0),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: active
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? HonestDonePalette.amber
                : Colors.white.withValues(alpha: 0.1),
            width: active ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: done ? HonestDonePalette.amber : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: done || active
                      ? HonestDonePalette.amber
                      : Colors.white38,
                  width: 1.8,
                ),
              ),
              child: done
                  ? const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: HonestDonePalette.black,
                    )
                  : active
                      ? Center(
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: HonestDonePalette.amber,
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                      : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    day,
                    style: _t(
                      9,
                      FontWeight.w800,
                      active ? HonestDonePalette.amber : Colors.white54,
                      ls: 1.0,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(
                      13,
                      FontWeight.w700,
                      done ? Colors.white60 : Colors.white,
                    ).copyWith(
                      decoration: done
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Slide 2 animation: animated Honest Check quiz card cycling and verifying.
class _HonestCheckAnimation extends StatefulWidget {
  const _HonestCheckAnimation();

  @override
  State<_HonestCheckAnimation> createState() => _HonestCheckAnimationState();
}

class _HonestCheckAnimationState extends State<_HonestCheckAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const options = [
      'Break work into focused blocks',
      'Multitask across 5 tabs at once',
      'Skip reviewing key takeaways',
    ];
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value;
        final verified = t > 0.55;
        final selected = t < 0.28 ? -1 : 0;

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'HONEST CHECK',
                  style: _t(10, FontWeight.w800, HonestDonePalette.amber,
                      ls: 1.1),
                ),
                const Spacer(),
                AnimatedOpacity(
                  opacity: verified ? 1.0 : 0.25,
                  duration: const Duration(milliseconds: 220),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: HonestDonePalette.amber,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'VERIFIED ✓',
                      style: _t(9, FontWeight.w800, HonestDonePalette.black,
                          ls: 0.8),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'What builds real momentum?',
              style: _t(16, FontWeight.w800, Colors.white),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < options.length; i++) ...[
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: selected == i
                      ? HonestDonePalette.amber.withValues(alpha: 0.18)
                      : Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected == i
                        ? HonestDonePalette.amber
                        : Colors.white.withValues(alpha: 0.1),
                    width: selected == i ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      selected == i
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 18,
                      color: selected == i
                          ? HonestDonePalette.amber
                          : Colors.white38,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        options[i],
                        style: _t(13, FontWeight.w600, Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              if (i < options.length - 1) const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }
}

/// Slide 3 animation: live sweeping focus ring + animated weekly progress bars.
class _FocusTrackAnimation extends StatefulWidget {
  const _FocusTrackAnimation();

  @override
  State<_FocusTrackAnimation> createState() => _FocusTrackAnimationState();
}

class _FocusTrackAnimationState extends State<_FocusTrackAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3800),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const heights = [0.35, 0.55, 0.45, 0.80, 0.65, 0.95, 0.50];
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_ctrl.value);
        final mins = (25 - (t * 25)).ceil().clamp(0, 25);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 118,
              height: 118,
              child: CustomPaint(
                painter: _OnboardingRingPainter(0.15 + 0.85 * t),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${mins.toString().padLeft(2, '0')}:00',
                        style: _t(22, FontWeight.w800, Colors.white),
                      ),
                      Text(
                        'FOCUSING',
                        style: _t(8, FontWeight.w800, HonestDonePalette.amber,
                            ls: 1.2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 62,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < heights.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Container(
                        width: 14,
                        height: 62 *
                            (heights[i] *
                                (0.55 +
                                    0.45 *
                                        math.sin(
                                          _ctrl.value * math.pi * 2 + i * 0.6,
                                        ).abs())),
                        decoration: BoxDecoration(
                          color: i == 5
                              ? HonestDonePalette.amber
                              : Colors.white.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OnboardingRingPainter extends CustomPainter {
  _OnboardingRingPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 7.0;
    final rect = (Offset.zero & size).deflate(w / 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = Colors.white.withValues(alpha: 0.14),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..color = HonestDonePalette.amber,
    );
  }

  @override
  bool shouldRepaint(_OnboardingRingPainter old) => old.progress != progress;
}

class _Dots extends StatelessWidget {
  const _Dots({required this.active, required this.count});

  final int active;
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == active ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == active ? p.amber : p.track,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}
