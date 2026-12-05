import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/coach_mascot.dart';
import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/components/task_actions.dart';
import 'package:personal_prod/l10n/app_strings.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/pages/focus_page.dart';
import 'package:personal_prod/pages/tasks_page.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/insights_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';

TextStyle _t(double size, FontWeight w, Color c, {double? ls, double? h}) =>
    GoogleFonts.outfit(
      fontSize: size,
      fontWeight: w,
      color: c,
      letterSpacing: ls,
      height: h,
    );

BoxDecoration _card(HonestDoneThemeColors p) => BoxDecoration(
  color: p.card,
  borderRadius: BorderRadius.circular(14),
  border: Border.all(color: p.border),
  boxShadow: p.isDark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x0A111111),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
);

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, this.onOpenGoals});

  final VoidCallback? onOpenGoals;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final s = context.s;
    final tasks = context.watch<TasksProvider>();
    final insights = context.watch<InsightsProvider>();
    final weekly = insights.weekly;
    final name = _firstName(context.watch<AuthProvider>().user?.displayName);

    final score = _focusScore(tasks.tasks);
    final completedCount = tasks.tasks.where((t) => t.isCompleted).length;
    final totalCount = tasks.tasks.length;
    final totalFocusSeconds = weekly?.totalFocusSeconds ?? 0;
    final greeting = s.greetingForHour(DateTime.now().hour);

    return ColoredBox(
      key: const ValueKey('home-dashboard'),
      color: p.bg,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: p.amber,
          onRefresh: () async {
            await Future.wait([
              tasks.load(force: true),
              insights.refresh(),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Header(),
                const SizedBox(height: 18),
                Text(
                  name.isEmpty ? greeting : '$greeting, $name',
                  style: _t(25, FontWeight.w800, p.ink, h: 1.15, ls: -0.4),
                ),
                const SizedBox(height: 4),
                Text(
                  s.dashboardSubtitle,
                  style: _t(13, FontWeight.w400, p.muted),
                ),
                const SizedBox(height: 18),
                _FocusAndScoreHeroCard(
                  totalSeconds: totalFocusSeconds,
                  hasPreviousWeek: weekly?.hasPreviousWeek ?? false,
                  weekOverWeekPct: weekly?.weekOverWeekPct ?? 0,
                  dailyFocus: weekly?.dailyFocus ?? const <DailyFocusPoint>[],
                  loading: insights.isInitialLoad,
                  score: score,
                  completed: completedCount,
                  total: totalCount,
                ),
                const SizedBox(height: 16),
                _HonestCheckAccuracyCard(
                  accuracyPct: weekly?.quizAccuracyPct ?? 0,
                  answeredCount: weekly?.quizAnsweredCount ?? 0,
                  needsReviewCount: weekly?.needsReviewTasksCount ?? 0,
                  advice: weekly?.quizAdvice ?? '',
                ),
                const SizedBox(height: 16),
                _TodayTasksCard(tasks: tasks),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _firstName(String? full) =>
      (full ?? '').trim().split(RegExp(r'\s+')).first;

  static String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning';
    if (h < 18) return 'Good Afternoon';
    return 'Good Evening';
  }

  static int _focusScore(List<Task> all) {
    if (all.isEmpty) return 0;
    final done = all.where((t) => t.isCompleted).length;
    return (done * 100 / all.length).round();
  }
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return Row(
      children: [
        const HonestDoneBrand(),
        const Spacer(),
        PressScale(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const FocusPage()),
          ),
          pressedScale: 0.93,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: p.isDark ? p.amber : HonestDonePalette.black,
              borderRadius: BorderRadius.circular(10),
              boxShadow: p.isDark
                  ? const []
                  : const [
                      BoxShadow(
                        color: Color(0x1F111111),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.play_arrow_rounded,
                  size: 16,
                  color: p.isDark ? HonestDonePalette.black : p.amber,
                ),
                const SizedBox(width: 4),
                Text(
                  context.s.focus,
                  style: _t(
                    12,
                    FontWeight.w800,
                    p.isDark ? HonestDonePalette.black : Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Unified Total Focus Time + Honest Score hero card with weekly M–S bars.
class _FocusAndScoreHeroCard extends StatelessWidget {
  const _FocusAndScoreHeroCard({
    required this.totalSeconds,
    required this.hasPreviousWeek,
    required this.weekOverWeekPct,
    required this.dailyFocus,
    required this.loading,
    required this.score,
    required this.completed,
    required this.total,
  });

  final int totalSeconds;
  final bool hasPreviousWeek;
  final int weekOverWeekPct;
  final List<DailyFocusPoint> dailyFocus;
  final bool loading;
  final int score;
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final formatted = _formatFocusDuration(totalSeconds);
    final isUp = weekOverWeekPct >= 0;

    const fallbackLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final values = List<int>.generate(
      7,
      (i) => i < dailyFocus.length ? dailyFocus[i].focusedSeconds : 0,
    );
    final labels = List<String>.generate(
      7,
      (i) => i < dailyFocus.length && dailyFocus[i].dayLabel.isNotEmpty
          ? dailyFocus[i].dayLabel
          : fallbackLabels[i],
    );
    final peak = math.max(1, values.reduce(math.max));

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.heroCard,
        borderRadius: BorderRadius.circular(16),
        border: p.isDark ? Border.all(color: p.heroBorder) : null,
        boxShadow: p.isDark
            ? const []
            : const [
                BoxShadow(
                  color: Color(0x26111111),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: p.amber,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: const Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: HonestDonePalette.black,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          context.s.focusTimeLabel,
                          style: _t(10, FontWeight.w700,
                              HonestDonePalette.faint,
                              ls: 1.0),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (loading)
                      SizedBox(
                        height: 26,
                        width: 26,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.amber,
                        ),
                      )
                    else
                      Text(
                        formatted,
                        style: _t(30, FontWeight.w800, Colors.white,
                            h: 1.05, ls: -0.6),
                      ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          context.s.thisWeek,
                          style:
                              _t(11, FontWeight.w500, HonestDonePalette.faint),
                        ),
                        if (hasPreviousWeek) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isUp
                                  ? p.amber.withValues(alpha: 0.2)
                                  : Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${isUp ? '+' : ''}$weekOverWeekPct% vs last wk',
                              style: _t(
                                10,
                                FontWeight.w700,
                                isUp ? p.amber : HonestDonePalette.faint,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                children: [
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: CustomPaint(
                      painter: _RingPainter(
                        score / 100,
                        Colors.white.withValues(alpha: 0.14),
                        p.amber,
                      ),
                      child: Center(
                        child: Text(
                          '$score%',
                          style: _t(15, FontWeight.w800, Colors.white),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.s.honestScoreLabel,
                    style: _t(9, FontWeight.w700, p.amber, ls: 0.8),
                  ),
                  Text(
                    '$completed/$total ${context.s.tasksWord}',
                    style: _t(10, FontWeight.w500, HonestDonePalette.faint),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.white.withValues(alpha: 0.1), height: 1),
          const SizedBox(height: 14),
          SizedBox(
            height: 82,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          child: Container(
                            width: 22,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: values[i] == 0
                                    ? 0.12
                                    : (values[i] / peak).clamp(0.18, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: values[i] == 0
                                        ? Colors.white.withValues(alpha: 0.18)
                                        : p.amber,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          labels[i],
                          style: _t(10, FontWeight.w700,
                              HonestDonePalette.faint),
                        ),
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

  static String _formatFocusDuration(int seconds) {
    if (seconds <= 0) return '0m';
    final totalMinutes = seconds ~/ 60;
    if (totalMinutes == 0) return '<1m';
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    if (hours == 0) return '${mins}m';
    if (mins == 0) return '${hours}h';
    return '${hours}h ${mins}m';
  }
}

/// Clean Honest Check Accuracy card moved from the retired Insights page.
class _HonestCheckAccuracyCard extends StatelessWidget {
  const _HonestCheckAccuracyCard({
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
    final needsMore =
        needsReviewCount > 0 || (answeredCount > 0 && accuracyPct < 50);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(p).copyWith(
        border: Border.all(
          color: needsMore
              ? const Color(0xFFEF4444).withValues(alpha: 0.5)
              : p.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CoachMascot(coachId: coach.id, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HONEST CHECK ACCURACY',
                      style: _t(10, FontWeight.w700, p.muted, ls: 0.9),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      answeredCount == 0
                          ? 'Answer task quizzes to track mastery'
                          : '$answeredCount questions answered · Coach ${coach.name}',
                      style: _t(12, FontWeight.w500, p.muted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: needsMore
                      ? const Color(0xFFEF4444).withValues(alpha: 0.12)
                      : p.amberSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  answeredCount == 0 ? '—' : '$accuracyPct%',
                  style: _t(
                    15,
                    FontWeight.w800,
                    needsMore ? const Color(0xFFDC2626) : p.amberDeep,
                  ),
                ),
              ),
            ],
          ),
          if (answeredCount > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (accuracyPct / 100).clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: p.track,
                valueColor: AlwaysStoppedAnimation(
                  needsMore ? const Color(0xFFDC2626) : p.amber,
                ),
              ),
            ),
          ],
          if (needsMore) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.isDark
                    ? const Color(0xFF2B1416)
                    : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: Color(0xFFDC2626),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      advice.isNotEmpty
                          ? advice
                          : 'Need to do more — review tasks under 50% and retake the quiz.',
                      style: _t(12, FontWeight.w600, p.inkSoft, h: 1.35),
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

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.trackColor, this.accentColor);
  final double value;
  final Color trackColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final rect = Offset.zero & size;
    final arc = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = trackColor;
    final fg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = accentColor;
    canvas.drawArc(arc, 0, math.pi * 2, false, base);
    canvas.drawArc(arc, -math.pi / 2, math.pi * 2 * value, false, fg);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.trackColor != trackColor ||
      old.accentColor != accentColor;
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: _t(10, FontWeight.w700, context.hd.muted, ls: 1));
}

class _TodayTasksCard extends StatefulWidget {
  const _TodayTasksCard({required this.tasks});
  final TasksProvider tasks;

  @override
  State<_TodayTasksCard> createState() => _TodayTasksCardState();
}

class _TodayTasksCardState extends State<_TodayTasksCard> {
  late DateTime _selectedDate;
  late DateTime _weekStart;

  @override
  void initState() {
    super.initState();
    _selectedDate = _day(DateTime.now());
    _weekStart = _startOfWeek(_selectedDate);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final list =
        widget.tasks.tasks.where((t) {
          final at = t.scheduleTime.toLocal();
          return _day(at) == _selectedDate;
        }).toList()..sort((a, b) {
          if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
          return a.scheduleTime.compareTo(b.scheduleTime);
        });

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel(context.s.scheduleLabel),
                  const SizedBox(height: 2),
                  Text(
                    _monthLabel(_selectedDate),
                    style: _t(16, FontWeight.w800, p.ink),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PressScale(
                    onTap: _chooseDate,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: p.surfaceMuted,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.calendar_month_outlined,
                        size: 18,
                        color: p.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PressScale(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const TasksPage()),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: p.surfaceMuted,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        context.s.viewAll,
                        style: _t(12, FontWeight.w700, p.ink),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _CalendarArrow(
                tooltip: 'Previous week',
                icon: Icons.chevron_left,
                onTap: () => _moveWeek(-1),
              ),
              for (var index = 0; index < 7; index++)
                Expanded(
                  child: _CalendarDay(
                    date: _weekStart.add(Duration(days: index)),
                    selected:
                        _weekStart.add(Duration(days: index)) == _selectedDate,
                    hasTasks: _hasTasksOn(
                      _weekStart.add(Duration(days: index)),
                    ),
                    onTap: () => setState(() {
                      _selectedDate = _weekStart.add(Duration(days: index));
                    }),
                  ),
                ),
              _CalendarArrow(
                tooltip: 'Next week',
                icon: Icons.chevron_right,
                onTap: () => _moveWeek(1),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: p.border, height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.checklist_rounded, size: 16, color: p.amberDeep),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Tasks for ${_selectedDateLabel(_selectedDate)}',
                  style: _t(13, FontWeight.w800, p.ink),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: list.isEmpty ? p.surfaceMuted : p.amberSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  list.isEmpty
                      ? '0 tasks'
                      : '${list.length} ${list.length == 1 ? 'task' : 'tasks'}',
                  style: _t(
                    11,
                    FontWeight.w800,
                    list.isEmpty ? p.muted : p.amberDeep,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (widget.tasks.isInitialLoad)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: p.amber,
                  ),
                ),
              ),
            )
          else if (list.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: p.surfaceMuted,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.event_available_rounded, size: 18, color: p.muted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${context.s.noTasksForDay} Tap a highlighted day above to see its tasks.',
                      style: _t(12, FontWeight.w500, p.muted, h: 1.35),
                    ),
                  ),
                ],
              ),
            )
          else
            for (var index = 0; index < list.length; index++) ...[
              _TaskRow(
                task: list[index],
                pending: widget.tasks.isPending(list[index].id),
              ),
              if (index != list.length - 1) const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }

  bool _hasTasksOn(DateTime date) => widget.tasks.tasks.any(
    (task) => _day(task.scheduleTime.toLocal()) == date,
  );

  void _moveWeek(int offset) {
    setState(() {
      _weekStart = _weekStart.add(Duration(days: offset * 7));
      _selectedDate = _weekStart;
    });
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'Choose a day to view its tasks',
    );
    if (date == null || !mounted) return;
    setState(() {
      _selectedDate = _day(date);
      _weekStart = _startOfWeek(_selectedDate);
    });
  }
}

class _CalendarArrow extends StatelessWidget {
  const _CalendarArrow({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    visualDensity: VisualDensity.compact,
    tooltip: tooltip,
    onPressed: onTap,
    icon: Icon(icon, size: 20, color: context.hd.muted),
  );
}

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({
    required this.date,
    required this.selected,
    required this.hasTasks,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool hasTasks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final selectedBg = p.isDark ? p.amber : HonestDonePalette.black;
    final selectedFg = p.isDark ? HonestDonePalette.black : Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${_weekdayShort(date.weekday)}, ${_monthLabel(date)}${hasTasks ? ', has tasks' : ''}',
      child: PressScale(
        onTap: onTap,
        pressedScale: 0.90,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            children: [
              Text(
                _weekdayShort(date.weekday),
                style: _t(10, FontWeight.w600, selected ? p.ink : p.muted),
              ),
              const SizedBox(height: 5),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? selectedBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '${date.day}',
                  style: _t(12, FontWeight.w700, selected ? selectedFg : p.ink),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: hasTasks
                      ? (selected ? p.amber : p.amberDeep)
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.task, required this.pending});
  final Task task;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final done = task.isCompleted;
    final locked = !done && isFutureTask(task);
    final at = task.scheduleTime.toLocal();
    final time =
        '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';

    return PressScale(
      onTap: pending ? null : () => toggleTask(context, task, !done),
      pressedScale: locked ? 1.0 : 0.97,
      haptic: !locked,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: (done || locked) ? p.surfaceMuted : p.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: done ? p.amber : Colors.transparent,
                border: Border.all(
                  color: done ? p.amber : (locked ? p.border : p.faint),
                  width: 1.8,
                ),
              ),
              child: done
                  ? const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: HonestDonePalette.black,
                    )
                  : locked
                      ? Icon(
                          Icons.lock_outline_rounded,
                          size: 12,
                          color: p.faint,
                        )
                      : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(
                      13,
                      FontWeight.w600,
                      (done || locked) ? p.faint : p.ink,
                    ).copyWith(
                      decoration: done
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                  if (task.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      task.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(11, FontWeight.w400, p.muted),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              done
                  ? context.s.done
                  : locked
                      ? context.s.upcoming
                      : time,
              style: _t(
                12,
                FontWeight.w600,
                done ? p.amberDeep : (locked ? p.faint : p.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

DateTime _startOfWeek(DateTime date) =>
    _day(date).subtract(Duration(days: date.weekday - DateTime.monday));

String _weekdayShort(int weekday) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];

String _monthLabel(DateTime date) {
  final month = const [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ][date.month - 1];
  return '$month ${date.year}';
}

String _selectedDateLabel(DateTime date) {
  final today = _day(DateTime.now());
  final tomorrow = today.add(const Duration(days: 1));
  final prefix = date == today
      ? 'Today'
      : date == tomorrow
      ? 'Tomorrow'
      : _weekdayShort(date.weekday);
  return '$prefix · ${_weekdayShort(date.weekday)}, ${date.month}/${date.day}';
}
