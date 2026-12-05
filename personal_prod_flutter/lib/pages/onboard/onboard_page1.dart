import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:personal_prod/components/coach_mascot.dart';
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

/// Animated 5-step Honest Done onboarding walkthrough covering all core
/// features: AI PDF/DOCX plans + reminders, 3 Coaches (Sunny/Spark/Grind),
/// Honest Check quizzes (50% rule), Focus Timer + Distraction Shield, and
/// Honest Score / Accuracy tracking.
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
  static const int _slideCount = 5;

  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _advance() {
    if (_page < _slideCount - 1) {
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
      _SlideCopy(
        eyebrow: s.onboardStep4Eyebrow,
        title: s.onboardStep4Title,
        body: s.onboardStep4Body,
      ),
      _SlideCopy(
        eyebrow: s.onboardStep5Eyebrow,
        title: s.onboardStep5Title,
        body: s.onboardStep5Body,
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
                                1 => const _CoachesShowcaseAnimation(),
                                2 => const _HonestCheckAnimation(),
                                3 => const _FocusShieldAnimation(),
                                _ => const _DashboardOverviewAnimation(),
                              },
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            slide.eyebrow,
                            style: _t(11, FontWeight.w800, p.amberDeep,
                                ls: 1.3),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            slide.title,
                            textAlign: TextAlign.center,
                            style: _t(25, FontWeight.w800, p.ink,
                                h: 1.15, ls: -0.4),
                          ),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              slide.body,
                              textAlign: TextAlign.center,
                              style: _t(13.5, FontWeight.w400, p.muted, h: 1.5),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              _Dots(active: _page, count: slides.length),
              const SizedBox(height: 18),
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

/// Slide 1: AI study plan generated from PDF/DOCX with preferred daily time & reminders.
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
      ('DAY 1 · 18:00', 'Read chapter & map concepts'),
      ('DAY 2 · 18:00', 'Practice core exercises'),
      ('DAY 3 · 18:00', 'Recall & pass Honest Check'),
    ];

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value;
        final planProgress = (0.15 + 0.85 * Curves.easeInOut.transform(t))
            .clamp(0.0, 1.0);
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
                        Icons.picture_as_pdf_rounded,
                        size: 13,
                        color: HonestDonePalette.amber,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'PDF · AI PLAN',
                        style: _t(10, FontWeight.w800, HonestDonePalette.amber,
                            ls: 1.0),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.notifications_active_rounded,
                        size: 12,
                        color: Colors.white70,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '18:00',
                        style: _t(10, FontWeight.w700, Colors.white70),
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
            const SizedBox(height: 16),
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
              if (i < items.length - 1) const SizedBox(height: 9),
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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

/// Slide 2: Spotlight animation cycling through Sunny, Spark, and Grind coaches.
class _CoachesShowcaseAnimation extends StatefulWidget {
  const _CoachesShowcaseAnimation();

  @override
  State<_CoachesShowcaseAnimation> createState() =>
      _CoachesShowcaseAnimationState();
}

class _CoachesShowcaseAnimationState extends State<_CoachesShowcaseAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4800),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  static const _rules = [
    'Easy quizzes · Finish timer anytime',
    'Medium quizzes · 200-char reflection to quit early',
    'Hard quizzes · Timer locked until 00:00',
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final activeIdx = (_ctrl.value * 3).floor().clamp(0, 2);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'CHOOSE YOUR COACH',
                  style: _t(10, FontWeight.w800, HonestDonePalette.amber,
                      ls: 1.1),
                ),
                const Spacer(),
                Text(
                  '3 MODES',
                  style: _t(10, FontWeight.w700, Colors.white54, ls: 0.9),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < kCoaches.length; i++) ...[
              _CoachSlideRow(
                coach: kCoaches[i],
                rule: _rules[i],
                active: i == activeIdx,
              ),
              if (i < kCoaches.length - 1) const SizedBox(height: 9),
            ],
          ],
        );
      },
    );
  }
}

class _CoachSlideRow extends StatelessWidget {
  const _CoachSlideRow({
    required this.coach,
    required this.rule,
    required this.active,
  });

  final CoachInfo coach;
  final String rule;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: active
            ? HonestDonePalette.amber.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active
              ? HonestDonePalette.amber
              : Colors.white.withValues(alpha: 0.1),
          width: active ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          CoachMascot(coachId: coach.id, size: 38),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      coach.name,
                      style: _t(14, FontWeight.w800, Colors.white),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      coach.pressureLabel,
                      style: _t(
                        10,
                        FontWeight.w700,
                        active ? HonestDonePalette.amber : Colors.white54,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  rule,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(11, FontWeight.w500, Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Slide 3: Animated Honest Check quiz verifying with 50% rule & score badge.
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
                  'HONEST CHECK · 50%+ TO PASS',
                  style: _t(10, FontWeight.w800, HonestDonePalette.amber,
                      ls: 0.9),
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
                      color: const Color(0xFF16A34A),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '80% · 4/5 ✓',
                      style: _t(9, FontWeight.w800, Colors.white, ls: 0.6),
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
            const SizedBox(height: 12),
            for (var i = 0; i < options.length; i++) ...[
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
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
                        style: _t(12.5, FontWeight.w600, Colors.white),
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

/// Slide 4: Focus timer countdown + on-device Distraction Shield badges.
class _FocusShieldAnimation extends StatefulWidget {
  const _FocusShieldAnimation();

  @override
  State<_FocusShieldAnimation> createState() => _FocusShieldAnimationState();
}

class _FocusShieldAnimationState extends State<_FocusShieldAnimation>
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
    const apps = ['TikTok', 'Instagram', 'YouTube'];
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_ctrl.value);
        final mins = (25 - (t * 25)).ceil().clamp(0, 25);
        final pulseIdx = (_ctrl.value * 3).floor().clamp(0, 2);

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
                        'SHIELD ON',
                        style: _t(8, FontWeight.w800, HonestDonePalette.amber,
                            ls: 1.2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: HonestDonePalette.amber.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.shield_rounded,
                    size: 13,
                    color: HonestDonePalette.amber,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'ON-DEVICE FOCUS SHIELD',
                    style: _t(9.5, FontWeight.w800, HonestDonePalette.amber,
                        ls: 0.9),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < apps.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: i == pulseIdx
                          ? HonestDonePalette.amber.withValues(alpha: 0.2)
                          : Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: i == pulseIdx
                            ? HonestDonePalette.amber
                            : Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.block_rounded,
                          size: 13,
                          color: i == pulseIdx
                              ? HonestDonePalette.amber
                              : Colors.white60,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          apps[i],
                          style: _t(11.5, FontWeight.w700, Colors.white),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Slide 5: Unified Dashboard preview — Total Focus Time, Honest Score, Accuracy & Bars.
class _DashboardOverviewAnimation extends StatefulWidget {
  const _DashboardOverviewAnimation();

  @override
  State<_DashboardOverviewAnimation> createState() =>
      _DashboardOverviewAnimationState();
}

class _DashboardOverviewAnimationState
    extends State<_DashboardOverviewAnimation>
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
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_ctrl.value);
        final score = (62 + (t * 26)).round().clamp(0, 100);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TOTAL FOCUS TIME',
                        style: _t(9, FontWeight.w800, Colors.white54, ls: 1.0),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '6h 40m',
                        style: _t(26, FontWeight.w800, Colors.white),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF16A34A).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '86% Quiz Accuracy',
                          style: _t(
                            10,
                            FontWeight.w800,
                            const Color(0xFF4ADE80),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 78,
                  height: 78,
                  child: CustomPaint(
                    painter: _OnboardingRingPainter(score / 100),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$score%',
                            style: _t(17, FontWeight.w800, Colors.white),
                          ),
                          Text(
                            'HONEST',
                            style: _t(7.5, FontWeight.w800,
                                HonestDonePalette.amber,
                                ls: 0.8),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 76,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (var i = 0; i < heights.length; i++)
                    Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          width: 16,
                          height: 54 *
                              (heights[i] *
                                  (0.58 +
                                      0.42 *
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
                        const SizedBox(height: 5),
                        Text(
                          days[i],
                          style: _t(
                            9.5,
                            FontWeight.w700,
                            i == 5 ? HonestDonePalette.amber : Colors.white54,
                          ),
                        ),
                      ],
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
