import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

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

/// Goal list backed by `GET /api/v1/goal/getGoal`.
class GoalsPage extends StatelessWidget {
  const GoalsPage({super.key});

  Future<void> _openAdd(BuildContext context) async {
    final created = await AddGoalSheet.show(context);
    if (created == true && context.mounted) {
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

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: AsyncViewBuilder(
          isLoading: goals.isInitialLoad,
          isEmpty: goals.isEmpty,
          error: goals.error,
          onRetry: () => goals.load(force: true),
          emptyChild: EmptyState(
            icon: Icons.track_changes,
            title: s.noGoalsTitle,
            message: s.noGoalsMessage,
            actionLabel: s.createAGoal,
            onAction: () => _openAdd(context),
          ),
          child: RefreshIndicator(
            onRefresh: () => goals.load(force: true),
            child: ListView(
              key: const ValueKey('goals-page'),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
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
                const SizedBox(height: 18),
                for (var i = 0; i < goals.goals.length; i++) ...[
                  _GoalCard(
                    key: ValueKey(goals.goals[i].id),
                    goal: goals.goals[i],
                    index: i,
                    onLongPress: () => _confirmDelete(context, goals.goals[i]),
                  ),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 4),
                _MomentumCard(milestones: weekTotal, active: goals.goals.length),
                const SizedBox(height: 80),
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
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    super.key,
    required this.goal,
    required this.index,
    required this.onLongPress,
  });

  final Goal goal;
  final int index;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final isComplete = goal.progress >= 100;
    final progressValue = (goal.progress / 100).clamp(0.0, 1.0);

    return PressScale(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => GoalDetailPage(goal: goal)),
      ),
      onLongPress: onLongPress,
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
