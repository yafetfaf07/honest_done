import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/pages/goals_page.dart';
import 'package:personal_prod/state/insights_provider.dart';
import 'package:personal_prod/state/load_state.dart';

const _bg = Color(0xFFF6F8FC);
const _cardBorder = Color(0xFFE6EAF2);
const _ink = Color(0xFF0F172A);
const _muted = Color(0xFF64748B);
const _green = Color(0xFF22C55E);
const _greenDeep = Color(0xFF15803D);
const _barTrack = Color(0xFFE3E8F8);
const _blue = Color(0xFF2563EB);
const _blueLight = Color(0xFF3B82F6);
const _peachBg = Color(0xFFFDE0CE);
const _peachBorder = Color(0xFFF6C7AA);
const _peachIcon = Color(0xFFFB923C);
const _peachText = Color(0xFF6E3410);
const _brown = Color(0xFF9A3412);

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
    final provider = context.watch<InsightsProvider>();
    final data = provider.weekly;

    if (provider.isInitialLoad) {
      return const ColoredBox(
        key: ValueKey('insights-page'),
        color: _bg,
        child: Center(
          child: CircularProgressIndicator(strokeWidth: 2, color: _greenDeep),
        ),
      );
    }

    if (data == null && provider.error != null) {
      return ColoredBox(
        key: const ValueKey('insights-page'),
        color: _bg,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Could not load insights',
                    style: _t(18, FontWeight.w800, _ink)),
                const SizedBox(height: 8),
                Text(provider.error!,
                    textAlign: TextAlign.center,
                    style: _t(13, FontWeight.w500, _muted)),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _greenDeep),
                  onPressed: () => provider.refresh(),
                  child: const Text('Retry'),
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
      color: _bg,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: _greenDeep,
          onRefresh: () => provider.refresh(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(streak: data?.streakDays ?? 0),
                const SizedBox(height: 18),
                Text('Your Insights', style: _t(26, FontWeight.w800, _ink)),
                const SizedBox(height: 4),
                Text(weekLabel, style: _t(13, FontWeight.w500, _muted)),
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
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
            ),
          ),
          child: const Icon(Icons.desktop_windows_rounded,
              size: 16, color: Color(0xFF99F6E4)),
        ),
        const SizedBox(width: 10),
        Text('FocusForge', style: _t(19, FontWeight.w800, _greenDeep)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFE8ECFA),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.local_fire_department,
                  size: 15, color: Color(0xFFEA580C)),
              const SizedBox(width: 4),
              Text('$streak', style: _t(13, FontWeight.w800, _ink)),
            ],
          ),
        ),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _cardBorder),
        boxShadow: const [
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
                    Text('TOTAL FOCUS TIME',
                        style: _t(11, FontWeight.w700, _muted, ls: 0.8)),
                    const SizedBox(height: 6),
                    Text(focusLabel,
                        style: _t(28, FontWeight.w800, _greenDeep)),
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
                        color: positive ? _greenDeep : _brown,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        deltaText,
                        style: _t(13, FontWeight.w800,
                            positive ? _greenDeep : _brown),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('vs last week', style: _t(12, FontWeight.w500, _muted)),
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
                            width: 30,
                            decoration: BoxDecoration(
                              color: _barTrack,
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: values[i] == 0
                                    ? 0.12
                                    : (values[i] / peak).clamp(0.18, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: _green,
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(labels[i],
                            style: _t(12, FontWeight.w600, _muted)),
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
                Text('GOALS COMPLETED',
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
                      Text('View Goals',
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      decoration: BoxDecoration(
        color: _peachBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _peachBorder),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: _peachIcon,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.auto_awesome,
                size: 26, color: Color(0xFF431407)),
          ),
          const SizedBox(height: 18),
          Text('Smart Focus Window',
              textAlign: TextAlign.center,
              style: _t(20, FontWeight.w800, _ink)),
          const SizedBox(height: 10),
          if (windowLabel == null)
            Text(
              'Complete a few focus sessions and we will highlight your peak 2-hour window here.',
              textAlign: TextAlign.center,
              style: _t(13, FontWeight.w500, _peachText, h: 1.55),
            )
          else
            Text.rich(
              TextSpan(
                style: _t(13, FontWeight.w500, _peachText, h: 1.55),
                children: [
                  const TextSpan(
                      text: 'Based on your activity, you focus best between '),
                  TextSpan(
                    text: windowLabel,
                    style: _t(13, FontWeight.w800, const Color(0xFF431407),
                        h: 1.55),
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F6FC),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _cardBorder),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Session Quality', style: _t(19, FontWeight.w800, _ink)),
              GestureDetector(
                onTap: () => _showInfo(context),
                child: const Icon(Icons.info_outline, size: 20, color: _muted),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _QualityRow(
            label: 'Deep Work',
            percent: deepWorkPct,
            color: _greenDeep,
          ),
          const SizedBox(height: 16),
          _QualityRow(
            label: 'Task Switching',
            percent: taskSwitchingPct,
            color: _brown,
          ),
          const SizedBox(height: 16),
          _QualityRow(
            label: 'Idle Time',
            percent: idleTimePct,
            color: _muted,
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
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: _t(13, FontWeight.w700, _ink)),
            Text('$percent%', style: _t(13, FontWeight.w700, color)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (percent / 100).clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: _barTrack,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}
