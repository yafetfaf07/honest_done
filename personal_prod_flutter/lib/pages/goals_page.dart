import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/coach_mascot.dart';
import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/components/state_views.dart';
import 'package:personal_prod/l10n/app_strings.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/pages/add_goal_sheet.dart';
import 'package:personal_prod/pages/goal_detail_page.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/goals_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';

TextStyle _t(double size, FontWeight w, Color c, {double? h, double? ls}) =>
    GoogleFonts.outfit(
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

String _date(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

enum _GoalFilter { active, completed, missed }

/// Goal list backed by `GET /api/v1/goal/getGoal` with Active / Completed /
/// Missed filter badges.
class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  _GoalFilter _filter = _GoalFilter.active;

  Future<void> _openAdd(BuildContext context) async {
    final created = await AddGoalSheet.show(context);
    if (created == true && context.mounted) {
      await context.read<GoalsProvider>().load(force: true);
    }
  }

  Future<void> _openEdit(BuildContext context, Goal goal) async {
    final updated = await AddGoalSheet.show(context, existingGoal: goal);
    if (updated == true && context.mounted) {
      await context.read<GoalsProvider>().load(force: true);
    }
  }

  Future<void> _confirmDelete(BuildContext context, Goal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete goal?'),
        content: Text(
          'This also deletes every task under "${goal.name}". This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final provider = context.read<GoalsProvider>();
    final ok = await provider.delete(goal.id);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.error ?? 'Could not delete that goal.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final s = context.s;
    final goals = context.watch<GoalsProvider>();
    final tasks = context.watch<TasksProvider>().tasks;
    final name = (context.watch<AuthProvider>().user?.displayName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .first;
    final greeting = s.greetingForHour(DateTime.now().hour);

    final week = _weekCounts(tasks);
    final weekTotal = week.fold<int>(0, (a, b) => a + b);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    bool isCompleted(Goal g) => g.progress >= 100;
    bool isMissed(Goal g) {
      final d = g.targetDate.toLocal();
      return !isCompleted(g) && DateTime(d.year, d.month, d.day).isBefore(today);
    }
    bool isActive(Goal g) => !isCompleted(g) && !isMissed(g);

    final activeList = goals.goals.where(isActive).toList();
    final completedList = goals.goals.where(isCompleted).toList();
    final missedList = goals.goals.where(isMissed).toList();
    final visible = switch (_filter) {
      _GoalFilter.active => activeList,
      _GoalFilter.completed => completedList,
      _GoalFilter.missed => missedList,
    };

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: AsyncViewBuilder(
          isLoading: goals.isInitialLoad,
          isEmpty: goals.isEmpty,
          error: goals.error,
          onRetry: () => goals.load(force: true),
          emptyChild: _EmptyGoalsView(
            title: s.noGoalsTitle,
            message: s.noGoalsMessage,
            actionLabel: s.createAGoal,
            onCreate: () => _openAdd(context),
          ),
          child: RefreshIndicator(
            onRefresh: () => goals.load(force: true),
            child: ListView(
              key: const ValueKey('goals-page'),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                const _Header(),
                const SizedBox(height: 20),
                Text(
                  name.isEmpty ? greeting : '$greeting, $name',
                  style: _t(24, FontWeight.w800, p.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  s.goalsSubtitle,
                  style: _t(14, FontWeight.w400, p.muted, h: 1.4),
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterBadge(
                        label: 'Active',
                        count: activeList.length,
                        selected: _filter == _GoalFilter.active,
                        onTap: () => setState(() => _filter = _GoalFilter.active),
                      ),
                      const SizedBox(width: 8),
                      _FilterBadge(
                        label: 'Completed',
                        count: completedList.length,
                        selected: _filter == _GoalFilter.completed,
                        onTap: () =>
                            setState(() => _filter = _GoalFilter.completed),
                      ),
                      const SizedBox(width: 8),
                      _FilterBadge(
                        label: 'Missed',
                        count: missedList.length,
                        selected: _filter == _GoalFilter.missed,
                        danger: true,
                        onTap: () => setState(() => _filter = _GoalFilter.missed),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (visible.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 28,
                    ),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          switch (_filter) {
                            _GoalFilter.active => Icons.flag_outlined,
                            _GoalFilter.completed => Icons.emoji_events_outlined,
                            _GoalFilter.missed => Icons.check_circle_outline,
                          },
                          size: 32,
                          color: p.muted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          switch (_filter) {
                            _GoalFilter.active => 'No active goals right now',
                            _GoalFilter.completed => 'No completed goals yet',
                            _GoalFilter.missed => 'No missed goals — nice work!',
                          },
                          style: _t(15, FontWeight.w800, p.ink),
                        ),
                      ],
                    ),
                  )
                else
                  for (var i = 0; i < visible.length; i++) ...[
                    _GoalCard(
                      key: ValueKey(visible[i].id),
                      goal: visible[i],
                      index: i,
                      onEdit: () => _openEdit(context, visible[i]),
                      onDelete: () => _confirmDelete(context, visible[i]),
                    ),
                    const SizedBox(height: 14),
                  ],
                const SizedBox(height: 6),
                _MomentumCard(milestones: weekTotal, active: activeList.length),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning';
    if (h < 18) return 'Good Afternoon';
    return 'Good Evening';
  }

  static List<int> _weekCounts(List<Task> tasks) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: now.weekday - 1));
    final counts = List<int>.filled(7, 0);
    for (final t in tasks) {
      final c = t.completeTime?.toLocal();
      if (!t.isCompleted || c == null) continue;
      final idx = DateTime(c.year, c.month, c.day).difference(monday).inDays;
      if (idx >= 0 && idx < 7) counts[idx]++;
    }
    return counts;
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final canPop = Navigator.of(context).canPop();
    final coach = coachInfoFromId(context.watch<AuthProvider>().user?.coachType);

    return Row(
      children: [
        if (canPop)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Icon(Icons.arrow_back, color: p.ink),
            ),
          ),
        const HonestDoneBrand(),
        const Spacer(),
        PressScale(
          onTap: () => CoachPickerSheet.show(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CoachMascot(coachId: coach.id, size: 22),
                const SizedBox(width: 6),
                Text(
                  coach.name,
                  style: _t(12, FontWeight.w800, p.ink),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Honest Done styled empty state for the Goals page.
class _EmptyGoalsView extends StatelessWidget {
  const _EmptyGoalsView({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onCreate,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final coach = coachInfoFromId(context.watch<AuthProvider>().user?.coachType);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Header(),
          const SizedBox(height: 36),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.border),
              boxShadow: p.isDark
                  ? const []
                  : const [
                      BoxShadow(
                        color: Color(0x12111111),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
            ),
            child: Column(
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: p.amberSoft,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: p.amberBorder),
                  ),
                  child: Center(
                    child: CoachMascot(coachId: coach.id, size: 64),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'READY WITH ${coach.name.toUpperCase()}',
                  style: _t(10, FontWeight.w800, p.amberDeep, ls: 1.3),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: _t(24, FontWeight.w800, p.ink),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: _t(14, FontWeight.w400, p.muted, h: 1.45),
                ),
                const SizedBox(height: 22),
                PressScale(
                  onTap: onCreate,
                  pressedScale: 0.97,
                  child: Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      color: p.amber,
                      borderRadius: BorderRadius.circular(10),
                      border: p.isDark
                          ? null
                          : Border.all(
                              color: HonestDonePalette.black,
                              width: 1.4,
                            ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          actionLabel,
                          style: _t(
                            15,
                            FontWeight.w800,
                            HonestDonePalette.black,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 19,
                          color: HonestDonePalette.black,
                        ),
                      ],
                    ),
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

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    super.key,
    required this.goal,
    required this.index,
    required this.onEdit,
    required this.onDelete,
  });

  final Goal goal;
  final int index;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final isComplete = goal.progress >= 100;
    final progressValue = (goal.progress / 100).clamp(0.0, 1.0);

    return PressScale(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => GoalDetailPage(goal: goal)),
      ),
      onLongPress: onDelete,
      pressedScale: 0.98,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
          boxShadow: p.isDark
              ? const []
              : const [
                  BoxShadow(
                    color: Color(0x0A111111),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isComplete
                        ? p.amber
                        : (p.isDark ? p.surfaceMuted : HonestDonePalette.black),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isComplete ? Icons.check_rounded : Icons.flag_rounded,
                    size: 18,
                    color: isComplete ? HonestDonePalette.black : p.amber,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    goal.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(17, FontWeight.w800, p.ink),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isComplete ? p.amber : p.amberSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${goal.progress}%',
                    style: _t(
                      12,
                      FontWeight.w800,
                      isComplete ? HonestDonePalette.black : p.amberDeep,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  iconSize: 20,
                  icon: Icon(Icons.more_vert_rounded, color: p.muted),
                  onSelected: (choice) {
                    if (choice == 'edit') onEdit();
                    if (choice == 'delete') onDelete();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Edit goal'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 18, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Delete', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                CoachBadge(coachId: goal.coachType),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.surfaceMuted,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule_rounded, size: 12, color: p.muted),
                      const SizedBox(width: 4),
                      Text(
                        goal.preferredTaskTime,
                        style: _t(11, FontWeight.w700, p.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (goal.description.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                goal.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _t(13, FontWeight.w400, p.muted, h: 1.45),
              ),
            ],
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progressValue,
                minHeight: 6,
                backgroundColor: p.track,
                valueColor: AlwaysStoppedAnimation(p.amber),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceMuted,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${goal.completedTaskCount}/${goal.taskCount} ${context.s.tasksWord}',
                    style: _t(11, FontWeight.w700, p.ink),
                  ),
                ),
                const SizedBox(width: 10),
                Icon(
                  Icons.calendar_today_outlined,
                  size: 12,
                  color: p.faint,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '${context.s.due} ${_date(goal.targetDate)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(11, FontWeight.w600, p.faint),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: p.muted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MomentumCard extends StatelessWidget {
  const _MomentumCard({required this.milestones, required this.active});

  final int milestones;
  final int active;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: p.heroCard,
        borderRadius: BorderRadius.circular(14),
        border: p.isDark ? Border.all(color: p.heroBorder) : null,
        boxShadow: p.isDark
            ? const []
            : const [
                BoxShadow(
                  color: Color(0x26111111),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      child: Column(
        children: [
          Text(
            context.s.momentumTitle,
            textAlign: TextAlign.center,
            style: _t(20, FontWeight.w800, Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            context.s.momentumSubtitle(milestones),
            textAlign: TextAlign.center,
            style: _t(13, FontWeight.w500, HonestDonePalette.faint, h: 1.45),
          ),
          const SizedBox(height: 18),
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.amber.withValues(alpha: 0.14),
              border: Border.all(color: p.amber, width: 2),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$active', style: _t(38, FontWeight.w800, p.amber)),
                Text(
                  context.s.activeGoalsBadge,
                  textAlign: TextAlign.center,
                  style: _t(8, FontWeight.w700, Colors.white70,
                      h: 1.3, ls: 1.2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


class _FilterBadge extends StatelessWidget {
  const _FilterBadge({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.danger = false,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final bg = selected
        ? (danger ? const Color(0xFFDC2626) : p.amber)
        : p.card;
    final fg = selected
        ? (danger ? Colors.white : HonestDonePalette.black)
        : p.ink;
    final countBg = selected
        ? (danger
            ? Colors.white.withValues(alpha: 0.22)
            : HonestDonePalette.black.withValues(alpha: 0.14))
        : p.surfaceMuted;

    return PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? (danger
                    ? const Color(0xFFDC2626)
                    : (p.isDark ? p.amber : HonestDonePalette.black))
                : p.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: _t(13, FontWeight.w800, fg)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: countBg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '$count',
                style: _t(11, FontWeight.w800, fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
