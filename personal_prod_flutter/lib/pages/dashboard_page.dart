import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/task_actions.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/pages/goals_page.dart';
import 'package:personal_prod/pages/tasks_page.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/goals_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';

/// Light "FocusForge" dashboard palette. Local to this page on purpose: the
/// design is a light, green-accented screen while the rest of the app theme is
/// dark.
abstract final class _D {
  static const bg = Color(0xFFF4F6FA);
  static const card = Colors.white;
  static const border = Color(0xFFE6EAF0);
  static const ink = Color(0xFF0F172A);
  static const muted = Color(0xFF64748B);
  static const faint = Color(0xFF94A3B8);
  static const green = Color(0xFF16A34A);
  static const greenDark = Color(0xFF15803D);
  static const greenSoft = Color(0xFFDCFCE7);
  static const blue = Color(0xFF2563EB);
  static const blueSoft = Color(0xFFDBEAFE);
  static const track = Color(0xFFE2E8F0);
  static const orange = Color(0xFFF97316);
  static const navy = Color(0xFF0F1B2D);
}

TextStyle _t(double size, FontWeight w, Color c, {double? ls, double? h}) =>
    GoogleFonts.outfit(
      fontSize: size,
      fontWeight: w,
      color: c,
      letterSpacing: ls,
      height: h,
    );

BoxDecoration _card() => BoxDecoration(
  color: _D.card,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: _D.border),
  boxShadow: const [
    BoxShadow(color: Color(0x0F0F172A), blurRadius: 12, offset: Offset(0, 4)),
  ],
);

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.onOpenFocus});

  final VoidCallback onOpenFocus;

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TasksProvider>();
    final goals = context.watch<GoalsProvider>();
    final name = _firstName(context.watch<AuthProvider>().user?.name);

    final score = _focusScore(tasks.tasks);
    final streak = _streak(tasks.tasks);

    return ColoredBox(
      key: const ValueKey('home-dashboard'),
      color: _D.bg,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(streak: streak),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'WELCOME BACK',
                          style: _t(10, FontWeight.w600, _D.muted, ls: 1),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          name.isEmpty ? _greeting() : '${_greeting()},\n$name',
                          style: _t(24, FontWeight.w800, _D.ink, h: 1.2),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_fire_department,
                        size: 16,
                        color: _D.orange,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$streak Days',
                        style: _t(12, FontWeight.w600, _D.muted),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _FocusScoreCard(score: score),
              const SizedBox(height: 16),
              _StartButton(onTap: onOpenFocus),
              const SizedBox(height: 16),
              _TodayTasksCard(tasks: tasks),
              const SizedBox(height: 16),
              _ActiveGoalsCard(goals: goals),
              const SizedBox(height: 16),
              const _UpcomingSessions(),
              const SizedBox(height: 16),
              _CoachInsight(streak: streak, name: name),
              const SizedBox(height: 20),
              Text('Weekly Progress', style: _t(18, FontWeight.w800, _D.ink)),
              const SizedBox(height: 12),
              _WeeklyChart(tasks: tasks.tasks),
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

  /// Share of tasks completed, as a percentage.
  static int _focusScore(List<Task> all) {
    if (all.isEmpty) return 0;
    final done = all.where((t) => t.isCompleted).length;
    return (done * 100 / all.length).round();
  }

  /// Consecutive days, ending today (or yesterday), with a completed task.
  static int _streak(List<Task> all) {
    final days = <DateTime>{
      for (final t in all)
        if (t.isCompleted && t.completeTime != null)
          _day(t.completeTime!.toLocal()),
    };
    var cursor = _day(DateTime.now());
    if (!days.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var n = 0;
    while (days.contains(cursor)) {
      n++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return n;
  }
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

class _Header extends StatelessWidget {
  const _Header({required this.streak});
  final int streak;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _D.green,
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Icon(Icons.bolt, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 8),
        Text('FocusForge', style: _t(17, FontWeight.w800, _D.ink)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _D.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _D.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.eco, size: 14, color: _D.green),
              const SizedBox(width: 4),
              Text('$streak', style: _t(12, FontWeight.w700, _D.ink)),
            ],
          ),
        ),
      ],
    );
  }
}

class _FocusScoreCard extends StatelessWidget {
  const _FocusScoreCard({required this.score});
  final int score;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Focus Score', style: _t(18, FontWeight.w800, _D.ink)),
                const SizedBox(height: 6),
                Text(
                  score >= 80
                      ? "You're in the top 5% of\ndeep workers today!"
                      : 'Complete more tasks to\nraise your score today.',
                  style: _t(12, FontWeight.w400, _D.muted, h: 1.4),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 72,
            height: 72,
            child: CustomPaint(
              painter: _RingPainter(score / 100),
              child: Center(
                child: Text('$score%', style: _t(15, FontWeight.w800, _D.ink)),
              ),
            ),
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
    const stroke = 7.0;
    final rect = Offset.zero & size;
    final arc = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = _D.greenSoft;
    final fg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = _D.green;
    canvas.drawArc(arc, 0, math.pi * 2, false, base);
    canvas.drawArc(arc, -math.pi / 2, math.pi * 2 * value, false, fg);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value;
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(14),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(colors: [_D.green, _D.greenDark]),
          boxShadow: const [
            BoxShadow(
              color: Color(0x4016A34A),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.timer_outlined, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Start Focus Session',
                  style: _t(14, FontWeight.w700, Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: _t(10, FontWeight.w700, _D.muted, ls: 1));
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
                  const _SectionLabel('TASK CALENDAR'),
                  const SizedBox(height: 3),
                  Text(
                    _monthLabel(_selectedDate),
                    style: _t(15, FontWeight.w700, _D.ink),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Choose a date',
                    onPressed: _chooseDate,
                    icon: const Icon(Icons.calendar_month_outlined),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const TasksPage()),
                    ),
                    child: Text(
                      'View All',
                      style: _t(12, FontWeight.w700, _D.green),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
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
          Row(
            children: [
              Text(
                _selectedDateLabel(_selectedDate),
                style: _t(13, FontWeight.w700, _D.ink),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (widget.tasks.isInitialLoad)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (list.isEmpty)
            Text(
              'No tasks scheduled for this day.',
              style: _t(13, FontWeight.w400, _D.muted),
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
    icon: Icon(icon, size: 20, color: _D.muted),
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
    final foreground = selected ? Colors.white : _D.ink;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${_weekdayShort(date.weekday)}, ${_monthLabel(date)}${hasTasks ? ', has tasks' : ''}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(
            children: [
              Text(
                _weekdayShort(date.weekday),
                style: _t(
                  9,
                  FontWeight.w600,
                  selected ? _D.greenDark : _D.muted,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                width: 31,
                height: 31,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? _D.green : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${date.day}',
                  style: _t(12, FontWeight.w700, foreground),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: hasTasks ? _D.green : Colors.transparent,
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
    final at = task.scheduleTime.toLocal();
    final time =
        '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: pending ? null : () => toggleTask(context, task, !done),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: done ? _D.bg : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _D.border),
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? _D.green : Colors.transparent,
                border: Border.all(
                  color: done ? _D.green : const Color(0xFF06B6D4),
                  width: 2,
                ),
              ),
              child: done
                  ? const Icon(Icons.check, size: 12, color: Colors.white)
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
                    style: _t(13, FontWeight.w600, done ? _D.faint : _D.ink)
                        .copyWith(
                          decoration: done
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                  ),
                  if (task.description.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      task.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _t(10, FontWeight.w400, _D.muted, h: 1.25),
                    ),
                  ],
                ],
              ),
            ),
            Text(
              done ? 'Done' : time,
              style: _t(12, FontWeight.w500, _D.muted),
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
  const _ActiveGoalsCard({required this.goals});
  final GoalsProvider goals;

  @override
  Widget build(BuildContext context) {
    final list = goals.goals.take(2).toList();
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
              GestureDetector(
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const GoalsPage())),
                child: const Icon(
                  Icons.track_changes,
                  size: 16,
                  color: _D.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (list.isEmpty)
            Text(
              'No active goals yet.',
              style: _t(13, FontWeight.w400, _D.muted),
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
                style: _t(12, FontWeight.w700, _D.ink),
              ),
            ),
            Text(
              '${goal.completedTaskCount}/${goal.taskCount} tasks',
              style: _t(11, FontWeight.w600, _D.blue),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (goal.progress / 100).clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: _D.blueSoft,
            valueColor: const AlwaysStoppedAnimation(_D.blue),
          ),
        ),
      ],
    );
  }
}

class _UpcomingSessions extends StatelessWidget {
  const _UpcomingSessions();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionLabel('UPCOMING SESSIONS'),
          const SizedBox(height: 12),
          SizedBox(
            height: 64,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: const [
                _SessionTile(
                  icon: Icons.groups,
                  title: 'Co-working Hub',
                  sub: 'In 15 mins',
                  tint: _D.greenSoft,
                  color: _D.green,
                ),
                SizedBox(width: 10),
                _SessionTile(
                  icon: Icons.headphones,
                  title: 'Lofi Live',
                  sub: 'In 1 hour',
                  tint: _D.blueSoft,
                  color: _D.blue,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.icon,
    required this.title,
    required this.sub,
    required this.tint,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String sub;
  final Color tint;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 168,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _D.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(12, FontWeight.w700, _D.ink),
                ),
                const SizedBox(height: 2),
                Text(sub, style: _t(10, FontWeight.w600, color)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CoachInsight extends StatelessWidget {
  const _CoachInsight({required this.streak, required this.name});
  final int streak;
  final String name;

  @override
  Widget build(BuildContext context) {
    final who = name.isEmpty ? '' : ', $name';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _D.navy,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 14,
                color: Color(0xFF4ADE80),
              ),
              const SizedBox(width: 6),
              Text(
                'COACH INSIGHT',
                style: _t(10, FontWeight.w700, const Color(0xFF4ADE80), ls: 1),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '"Momentum is built one small win at a time. Your $streak-day streak is the foundation of your success$who."',
            style: _t(18, FontWeight.w800, Colors.white, h: 1.3),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Get Detailed Tips',
              style: _t(11, FontWeight.w600, Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  const _WeeklyChart({required this.tasks});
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
      height: 220,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: _card(),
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
                        heightFactor: counts[i] == 0 ? 0.04 : counts[i] / peak,
                        child: Container(
                          width: 14,
                          decoration: BoxDecoration(
                            color: i == now.weekday - 1
                                ? _D.green
                                : (counts[i] == 0 ? _D.track : _D.greenSoft),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    labels[i],
                    style: _t(
                      10,
                      FontWeight.w600,
                      i == now.weekday - 1 ? _D.green : _D.muted,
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
