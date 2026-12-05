import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/coach_mascot.dart';
import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/l10n/app_strings.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/pages/goals_page.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/insights_provider.dart';
import 'package:personal_prod/state/load_state.dart';

const _bg = HonestDonePalette.bg;
const _cardBorder = HonestDonePalette.border;
const _ink = HonestDonePalette.black;
const _muted = HonestDonePalette.muted;
const _green = HonestDonePalette.amber;
const _greenDeep = HonestDonePalette.amberDeep;
const _barTrack = HonestDonePalette.track;
const _blue = HonestDonePalette.black;
const _blueLight = HonestDonePalette.charcoal;
const _peachBg = HonestDonePalette.amberSoft;
const _peachBorder = HonestDonePalette.amberBorder;
const _peachIcon = HonestDonePalette.amber;
const _peachText = HonestDonePalette.black;
const _brown = HonestDonePalette.amberDeep;

TextStyle _t(double size, FontWeight w, Color c, {double? h, double? ls}) =>
    GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
      letterSpacing: ls,
    );

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Weekly insights screen backed by `GET /api/v1/insights/weekly`.
class StatsPage extends StatefulWidget {
  const StatsPage({super.key, this.onOpenGoals});

  /// Switches to the Goals tab when hosted inside [HomePage].
  final VoidCallback? onOpenGoals;

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final insights = context.read<InsightsProvider>();
      if (insights.state == LoadState.idle) {
        insights.load();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final provider = context.watch<InsightsProvider>();
    final data = provider.weekly;

    if (provider.isInitialLoad) {
      return ColoredBox(
        key: const ValueKey('insights-page'),
        color: p.bg,
        child: Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: p.amber),
        ),
      );
    }

    if (data == null && provider.error != null) {
      return ColoredBox(
        key: const ValueKey('insights-page'),
        color: p.bg,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(context.s.couldNotLoadInsights,
                    style: _t(18, FontWeight.w800, p.ink)),
                const SizedBox(height: 8),
                Text(provider.error!,
                    textAlign: TextAlign.center,
                    style: _t(13, FontWeight.w500, p.muted)),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.amber,
                    foregroundColor: HonestDonePalette.black,
                  ),
                  onPressed: () => provider.refresh(),
                  child: Text(context.s.retry),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final now = DateTime.now();
    final fallbackStart =
        DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final weekStart = data?.weekStart ?? fallbackStart;
    final weekEnd = data?.weekEnd ?? fallbackStart.add(const Duration(days: 6));
    final weekLabel =
        'Week of ${_months[weekStart.month - 1]} ${weekStart.day} - '
        '${_months[weekEnd.month - 1]} ${weekEnd.day}';

    final totalMinutes = (data?.totalFocusSeconds ?? 0) ~/ 60;
    final focusLabel = '${totalMinutes ~/ 60}h ${totalMinutes % 60}m';

    final daily = data?.dailyFocus ?? const <DailyFocusPoint>[];
    final windowLabel = _formatWindow(
      data?.bestWindowStartHour,
      data?.bestWindowEndHour,
    );

    return ColoredBox(
      key: const ValueKey('insights-page'),
      color: p.bg,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: p.amber,
          onRefresh: () => provider.refresh(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(streak: data?.streakDays ?? 0),
                const SizedBox(height: 18),
                Text(context.s.yourInsights,
                    style: _t(26, FontWeight.w800, p.ink)),
                const SizedBox(height: 4),
                Text(weekLabel, style: _t(13, FontWeight.w500, p.muted)),
                const SizedBox(height: 20),
                _TotalFocusCard(
                  focusLabel: focusLabel,
                  deltaPct: data?.weekOverWeekPct ?? 0,
                  daily: daily,
                ),
                const SizedBox(height: 18),
                _GoalsCompletedCard(
                  percent: data?.goalsCompletedPct ?? 0,
                  totalGoals: data?.activeGoalsCount ?? 0,
                  remainingGoals: data?.remainingGoalsCount ?? 0,
                  onViewGoals: () {
                    if (widget.onOpenGoals != null) {
                      widget.onOpenGoals!();
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const GoalsPage()),
                      );
                    }
                  },
                ),
                const SizedBox(height: 18),
                _SmartFocusWindowCard(windowLabel: windowLabel),
                const SizedBox(height: 18),
                _SessionQualityCard(
                  deepWorkPct: data?.deepWorkPct ?? 0,
                  taskSwitchingPct: data?.taskSwitchingPct ?? 0,
                  idleTimePct: data?.idleTimePct ?? 0,
                ),
                const SizedBox(height: 18),
                _HonestCheckAnalyticsCard(
                  accuracyPct: data?.quizAccuracyPct ?? 0,
                  answeredCount: data?.quizAnsweredCount ?? 0,
                  needsReviewCount: data?.needsReviewTasksCount ?? 0,
                  advice: data?.quizAdvice ?? '',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String? _formatWindow(int? startHour, int? endHour) {
    if (startHour == null || endHour == null) return null;
    return '${_hourLabel(startHour)} and ${_hourLabel(endHour)}';
  }

  static String _hourLabel(int hour) {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    return '$h ${hour >= 12 ? 'PM' : 'AM'}';
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.streak});
  final int streak;

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        HonestDoneBrand(),
      ],
    );
  }
}

class _TotalFocusCard extends StatelessWidget {
  const _TotalFocusCard({
    required this.focusLabel,
    required this.deltaPct,
    required this.daily,
  });

  final String focusLabel;
  final int deltaPct;
  final List<DailyFocusPoint> daily;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    const fallbackLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final values = List<int>.generate(
      7,
      (i) => i < daily.length ? daily[i].focusedSeconds : 0,
    );
    final labels = List<String>.generate(
      7,
      (i) => i < daily.length && daily[i].dayLabel.isNotEmpty
          ? daily[i].dayLabel
          : fallbackLabels[i],
    );
    final peak = math.max(1, values.reduce(math.max));
    final positive = deltaPct >= 0;
    final deltaText = '${positive ? '+' : ''}$deltaPct%';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
        boxShadow: p.isDark
            ? const []
            : const [
                BoxShadow(
                  color: Color(0x0D0F172A),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.s.totalFocusTimeLabel,
                        style: _t(11, FontWeight.w700, p.muted, ls: 0.8)),
                    const SizedBox(height: 6),
                    Text(focusLabel,
                        style: _t(28, FontWeight.w800, p.ink)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        positive ? Icons.trending_up : Icons.trending_down,
                        size: 16,
                        color: p.amberDeep,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        deltaText,
                        style: _t(13, FontWeight.w800, p.amberDeep),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(context.s.vsLastWeek,
                      style: _t(12, FontWeight.w500, p.muted)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 26),
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          child: Container(
                            width: 26,
                            decoration: BoxDecoration(
                              color: p.track,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: values[i] == 0
                                    ? 0.12
                                    : (values[i] / peak).clamp(0.18, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: p.amber,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(labels[i],
                            style: _t(12, FontWeight.w600, p.muted)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalsCompletedCard extends StatelessWidget {
  const _GoalsCompletedCard({
    required this.percent,
    required this.totalGoals,
    required this.remainingGoals,
    required this.onViewGoals,
  });

  final int percent;
  final int totalGoals;
  final int remainingGoals;
  final VoidCallback onViewGoals;

  @override
  Widget build(BuildContext context) {
    final message = totalGoals == 0
        ? 'Create a goal to start tracking your\nweekly progress!'
        : remainingGoals == 0
            ? "You've hit all your active goals\nthis week!"
            : "You're $remainingGoals ${remainingGoals == 1 ? 'goal' : 'goals'} away from hitting your\nweekly target!";

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_blueLight, _blue],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.s.goalsCompletedLabel,
                    style: _t(11, FontWeight.w700,
                        Colors.white.withValues(alpha: 0.85),
                        ls: 0.9)),
                const SizedBox(height: 8),
                Text('$percent%', style: _t(36, FontWeight.w800, Colors.white)),
                const SizedBox(height: 10),
                Text(
                  message,
                  style: _t(14, FontWeight.w500,
                      Colors.white.withValues(alpha: 0.92),
                      h: 1.45),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _blue,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: onViewGoals,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(context.s.viewGoals,
                          style: _t(13, FontWeight.w700, _blue)),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward, size: 15),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: -26,
            bottom: -26,
            child: IgnorePointer(
              child: Container(
                width: 124,
                height: 124,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SmartFocusWindowCard extends StatelessWidget {
  const _SmartFocusWindowCard({required this.windowLabel});

  final String? windowLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      decoration: BoxDecoration(
        color: p.amberSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.amberBorder),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: p.amber,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.auto_awesome,
                size: 26, color: HonestDonePalette.black),
          ),
          const SizedBox(height: 18),
          Text(context.s.smartFocusWindow,
              textAlign: TextAlign.center,
              style: _t(20, FontWeight.w800, p.ink)),
          const SizedBox(height: 10),
          if (windowLabel == null)
            Text(
              'Complete a few focus sessions and we will highlight your peak 2-hour window here.',
              textAlign: TextAlign.center,
              style: _t(13, FontWeight.w500, p.inkSoft, h: 1.55),
            )
          else
            Text.rich(
              TextSpan(
                style: _t(13, FontWeight.w500, p.inkSoft, h: 1.55),
                children: [
                  const TextSpan(
                      text: 'Based on your activity, you focus best between '),
                  TextSpan(
                    text: windowLabel,
                    style: _t(13, FontWeight.w800, p.ink, h: 1.55),
                  ),
                  const TextSpan(
                    text:
                        '. Consider scheduling high-effort tasks during this time!',
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );
  }
}

class _SessionQualityCard extends StatelessWidget {
  const _SessionQualityCard({
    required this.deepWorkPct,
    required this.taskSwitchingPct,
    required this.idleTimePct,
  });

  final int deepWorkPct;
  final int taskSwitchingPct;
  final int idleTimePct;

  void _showInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Session Quality'),
        content: const Text(
          'Calculated from your focus sessions this week: Deep Work is uninterrupted '
          'focus time, Task Switching reflects app switches or pauses, and Idle Time '
          'is total paused duration.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(context.s.sessionQuality,
                  style: _t(19, FontWeight.w800, p.ink)),
              GestureDetector(
                onTap: () => _showInfo(context),
                child: Icon(Icons.info_outline, size: 20, color: p.muted),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _QualityRow(
            label: context.s.deepWork,
            percent: deepWorkPct,
            color: p.amber,
          ),
          const SizedBox(height: 16),
          _QualityRow(
            label: context.s.taskSwitching,
            percent: taskSwitchingPct,
            color: p.amberDeep,
          ),
          const SizedBox(height: 16),
          _QualityRow(
            label: context.s.idleTime,
            percent: idleTimePct,
            color: p.muted,
          ),
        ],
      ),
    );
  }
}

class _QualityRow extends StatelessWidget {
  const _QualityRow({
    required this.label,
    required this.percent,
    required this.color,
  });

  final String label;
  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: _t(13, FontWeight.w700, p.ink)),
            Text('$percent%', style: _t(13, FontWeight.w700, color)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (percent / 100).clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: p.track,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}


class _HonestCheckAnalyticsCard extends StatelessWidget {
  const _HonestCheckAnalyticsCard({
    required this.accuracyPct,
    required this.answeredCount,
    required this.needsReviewCount,
    required this.advice,
  });

  final int accuracyPct;
  final int answeredCount;
  final int needsReviewCount;
  final String advice;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final coach = coachInfoFromId(context.watch<AuthProvider>().user?.coachType);
    final needsMore = needsReviewCount > 0 || (answeredCount > 0 && accuracyPct < 50);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: needsMore ? const Color(0xFFFCA5A5) : p.border,
          width: needsMore ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CoachMascot(coachId: coach.id, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Honest Check Accuracy',
                      style: _t(17, FontWeight.w800, p.ink),
                    ),
                    Text(
                      answeredCount == 0
                          ? 'Answer task quizzes to track mastery'
                          : '$answeredCount questions answered',
                      style: _t(12, FontWeight.w500, p.muted),
                    ),
                  ],
                ),
              ),
              Text(
                answeredCount == 0 ? '—' : '$accuracyPct%',
                style: _t(
                  22,
                  FontWeight.w800,
                  needsMore ? const Color(0xFFDC2626) : p.amberDeep,
                ),
              ),
            ],
          ),
          if (answeredCount > 0) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (accuracyPct / 100).clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: p.track,
                valueColor: AlwaysStoppedAnimation(
                  needsMore ? const Color(0xFFDC2626) : p.amber,
                ),
              ),
            ),
          ],
          if (needsMore) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.isDark
                    ? const Color(0xFF2B1416)
                    : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.trending_up_rounded,
                    size: 18,
                    color: Color(0xFFEF4444),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Need to do more',
                          style: _t(13, FontWeight.w800, const Color(0xFFEF4444)),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          advice.isNotEmpty
                              ? advice
                              : 'You scored under 50% on recent checks. Review those tasks and retake the quiz.',
                          style: _t(12, FontWeight.w500, p.muted, h: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
