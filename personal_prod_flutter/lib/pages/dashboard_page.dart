import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/components/task_actions.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/pages/focus_page.dart';
import 'package:personal_prod/pages/tasks_page.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/goals_provider.dart';
import 'package:personal_prod/state/insights_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';

typedef _P = HonestDonePalette;

TextStyle _t(double size, FontWeight w, Color c, {double? ls, double? h}) =>
    GoogleFonts.outfit(
      fontSize: size,
      fontWeight: w,
      color: c,
      letterSpacing: ls,
      height: h,
    );

BoxDecoration _card() => BoxDecoration(
  color: _P.card,
  borderRadius: BorderRadius.circular(14),
  border: Border.all(color: _P.border),
  boxShadow: const [
    BoxShadow(color: Color(0x0A111111), blurRadius: 12, offset: Offset(0, 3)),
  ],
);

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, this.onOpenGoals});

  final VoidCallback? onOpenGoals;

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TasksProvider>();
    final goals = context.watch<GoalsProvider>();
    final insights = context.watch<InsightsProvider>();
    final name = _firstName(context.watch<AuthProvider>().user?.displayName);

    final score = _focusScore(tasks.tasks);
    final completedCount = tasks.tasks.where((t) => t.isCompleted).length;
    final totalCount = tasks.tasks.length;
    final totalFocusSeconds = insights.weekly?.totalFocusSeconds ?? 0;

    return ColoredBox(
      key: const ValueKey('home-dashboard'),
      color: _P.bg,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Header(),
              const SizedBox(height: 18),
              Text(
                name.isEmpty ? _greeting() : '${_greeting()}, $name',
                style: _t(25, FontWeight.w800, _P.black, h: 1.15, ls: -0.4),
              ),
              const SizedBox(height: 4),
              Text(
                'Stay honest with your time and finish what matters.',
                style: _t(13, FontWeight.w400, _P.muted),
              ),
              const SizedBox(height: 18),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _TotalFocusTimeCard(
                        totalSeconds: totalFocusSeconds,
                        hasPreviousWeek:
                            insights.weekly?.hasPreviousWeek ?? false,
                        weekOverWeekPct: insights.weekly?.weekOverWeekPct ?? 0,
                        loading: insights.isInitialLoad,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _FocusScoreCard(
                        score: score,
                        completed: completedCount,
                        total: totalCount,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _TodayTasksCard(tasks: tasks),
              const SizedBox(height: 16),
              _ActiveGoalsCard(goals: goals, onOpenGoals: onOpenGoals),
              const SizedBox(height: 16),
              _WeeklyChartCard(tasks: tasks.tasks),
            ],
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
              color: _P.black,
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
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
                const Icon(
                  Icons.play_arrow_rounded,
                  size: 16,
                  color: _P.amber,
                ),
                const SizedBox(width: 4),
                Text(
                  'Focus',
                  style: _t(12, FontWeight.w800, Colors.white),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TotalFocusTimeCard extends StatelessWidget {
  const _TotalFocusTimeCard({
    required this.totalSeconds,
    required this.hasPreviousWeek,
    required this.weekOverWeekPct,
    required this.loading,
  });

  final int totalSeconds;
  final bool hasPreviousWeek;
  final int weekOverWeekPct;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final formatted = _formatFocusDuration(totalSeconds);
    final isUp = weekOverWeekPct >= 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _P.black,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26111111),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _P.amber,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.schedule_rounded,
                  size: 16,
                  color: _P.black,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'FOCUS TIME',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(10, FontWeight.w700, _P.faint, ls: 0.9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (loading)
            const SizedBox(
              height: 26,
              width: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _P.amber,
              ),
            )
          else
            Text(
              formatted,
              style: _t(26, FontWeight.w800, Colors.white, h: 1.05, ls: -0.5),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('This week', style: _t(11, FontWeight.w500, _P.faint)),
              if (hasPreviousWeek) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isUp
                        ? _P.amber.withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${isUp ? '+' : ''}$weekOverWeekPct%',
                    style: _t(
                      10,
                      FontWeight.w700,
                      isUp ? _P.amber : _P.faint,
                    ),
                  ),
                ),
              ],
            ],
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

class _FocusScoreCard extends StatelessWidget {
  const _FocusScoreCard({
    required this.score,
    required this.completed,
    required this.total,
  });

  final int score;
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'HONEST SCORE',
            style: _t(10, FontWeight.w700, _P.muted, ls: 0.9),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                width: 54,
                height: 54,
                child: CustomPaint(
                  painter: _RingPainter(score / 100),
                  child: Center(
                    child: Text(
                      '$score%',
                      style: _t(13, FontWeight.w800, _P.black),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$completed/$total',
                      style: _t(17, FontWeight.w800, _P.black),
                    ),
                    Text(
                      'tasks done',
                      style: _t(11, FontWeight.w500, _P.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final rect = Offset.zero & size;
    final arc = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = _P.track;
    final fg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = _P.amber;
    canvas.drawArc(arc, 0, math.pi * 2, false, base);
    canvas.drawArc(arc, -math.pi / 2, math.pi * 2 * value, false, fg);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value;
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: _t(10, FontWeight.w700, _P.muted, ls: 1));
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
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionLabel('SCHEDULE'),
                  const SizedBox(height: 2),
                  Text(
                    _monthLabel(_selectedDate),
                    style: _t(16, FontWeight.w800, _P.black),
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
                        color: _P.surfaceMuted,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.calendar_month_outlined,
                        size: 18,
                        color: _P.black,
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
                        color: _P.surfaceMuted,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'View all',
                        style: _t(12, FontWeight.w700, _P.black),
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
          Text(
            _selectedDateLabel(_selectedDate),
            style: _t(13, FontWeight.w700, _P.black),
          ),
          const SizedBox(height: 8),
          if (widget.tasks.isInitialLoad)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _P.amber,
                  ),
                ),
              ),
            )
          else if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'No tasks scheduled for this day.',
                style: _t(13, FontWeight.w400, _P.muted),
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
    icon: Icon(icon, size: 20, color: _P.muted),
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
                style: _t(
                  10,
                  FontWeight.w600,
                  selected ? _P.black : _P.muted,
                ),
              ),
              const SizedBox(height: 5),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? _P.black : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '${date.day}',
                  style: _t(
                    12,
                    FontWeight.w700,
                    selected ? Colors.white : _P.black,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: hasTasks
                      ? (selected ? _P.amber : _P.amberDeep)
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
          color: (done || locked) ? _P.surfaceMuted : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _P.border),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: done ? _P.amber : Colors.transparent,
                border: Border.all(
                  color: done ? _P.amber : (locked ? _P.border : _P.faint),
                  width: 1.8,
                ),
              ),
              child: done
                  ? const Icon(Icons.check_rounded, size: 14, color: _P.black)
                  : locked
                      ? const Icon(
                          Icons.lock_outline_rounded,
                          size: 12,
                          color: _P.faint,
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
                      (done || locked) ? _P.faint : _P.black,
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
                      style: _t(11, FontWeight.w400, _P.muted),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              done
                  ? 'Done'
                  : locked
                      ? 'Upcoming'
                      : time,
              style: _t(
                12,
                FontWeight.w600,
                done ? _P.amberDeep : (locked ? _P.faint : _P.muted),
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

class _ActiveGoalsCard extends StatelessWidget {
  const _ActiveGoalsCard({required this.goals, this.onOpenGoals});
  final GoalsProvider goals;
  final VoidCallback? onOpenGoals;

  @override
  Widget build(BuildContext context) {
    final today = _day(DateTime.now());
    final list = goals.goals
        .where((g) => !_day(g.targetDate.toLocal()).isBefore(today))
        .take(3)
        .toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SectionLabel('ACTIVE GOALS'),
              if (onOpenGoals != null)
                PressScale(
                  onTap: onOpenGoals,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _P.surfaceMuted,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'See all',
                      style: _t(12, FontWeight.w700, _P.black),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (list.isEmpty)
            Text(
              'No active goals yet. Tap + New Goal to start.',
              style: _t(13, FontWeight.w400, _P.muted),
            )
          else
            for (var i = 0; i < list.length; i++) ...[
              if (i > 0) const SizedBox(height: 14),
              _GoalRow(goal: list[i]),
            ],
        ],
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.goal});
  final Goal goal;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                goal.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(13, FontWeight.w700, _P.black),
              ),
            ),
            Text(
              '${goal.completedTaskCount}/${goal.taskCount} tasks',
              style: _t(11, FontWeight.w700, _P.amberDeep),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (goal.progress / 100).clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: _P.track,
            valueColor: const AlwaysStoppedAnimation(_P.black),
          ),
        ),
      ],
    );
  }
}

class _WeeklyChartCard extends StatelessWidget {
  const _WeeklyChartCard({required this.tasks});
  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = _day(now).subtract(Duration(days: now.weekday - 1));
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    final counts = List<int>.filled(7, 0);
    for (final t in tasks) {
      final c = t.completeTime;
      if (!t.isCompleted || c == null) continue;
      final idx = _day(c.toLocal()).difference(monday).inDays;
      if (idx >= 0 && idx < 7) counts[idx]++;
    }
    final peak = math.max(1, counts.reduce(math.max));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionLabel('WEEKLY PROGRESS'),
          const SizedBox(height: 14),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor:
                                  counts[i] == 0 ? 0.07 : counts[i] / peak,
                              child: Container(
                                width: 16,
                                decoration: BoxDecoration(
                                  color: i == now.weekday - 1
                                      ? _P.amber
                                      : (counts[i] == 0
                                          ? _P.track
                                          : _P.charcoal),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          labels[i],
                          style: _t(
                            11,
                            FontWeight.w700,
                            i == now.weekday - 1 ? _P.black : _P.muted,
                          ),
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
}
