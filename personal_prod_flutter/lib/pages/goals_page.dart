import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/components/state_views.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/pages/add_goal_sheet.dart';
import 'package:personal_prod/pages/goal_detail_page.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/goals_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';

const _bg = HonestDonePalette.bg;
const _ink = HonestDonePalette.black;
const _muted = HonestDonePalette.muted;
const _faint = HonestDonePalette.faint;
const _green = HonestDonePalette.amber;
const _greenDeep = HonestDonePalette.amberDeep;
const _greenSoft = HonestDonePalette.amberSoft;
const _blue = HonestDonePalette.black;
const _blueSoft = HonestDonePalette.surfaceMuted;
const _track = HonestDonePalette.track;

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

String _date(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';
String _monthYear(DateTime d) => '${_months[d.month - 1]} ${d.year}';

/// Goal list backed by `GET /api/v1/goal/getGoal`, styled as the FocusForge
/// goals screen: goal cards, a momentum banner and a weekly focus pulse.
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
    final goals = context.watch<GoalsProvider>();
    final tasks = context.watch<TasksProvider>().tasks;
    final name = (context.watch<AuthProvider>().user?.displayName ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .first;

    final week = _weekCounts(tasks);
    final weekTotal = week.fold<int>(0, (a, b) => a + b);

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        bottom: false,
        child: AsyncViewBuilder(
          isLoading: goals.isInitialLoad,
          isEmpty: goals.isEmpty,
          error: goals.error,
          onRetry: () => goals.load(force: true),
          emptyChild: EmptyState(
            icon: Icons.track_changes,
            title: 'No goals yet',
            message: 'Create your first goal and start breaking it into tasks.',
            actionLabel: 'Create a goal',
            onAction: () => _openAdd(context),
          ),
          child: RefreshIndicator(
            onRefresh: () => goals.load(force: true),
            child: ListView(
              key: const ValueKey('goals-page'),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                const _Header(),
                const SizedBox(height: 22),
                Text(
                  name.isEmpty ? '${_greeting()}' : '${_greeting()}, $name',
                  style: _t(24, FontWeight.w800, _ink),
                ),
                const SizedBox(height: 4),
                Text(
                  'Keep that momentum going. You\'re closer\nthan yesterday.',
                  style: _t(14, FontWeight.w400, _muted, h: 1.4),
                ),
                const SizedBox(height: 18),
                for (var i = 0; i < goals.goals.length; i++) ...[
                  _GoalCard(
                    key: ValueKey(goals.goals[i].id),
                    goal: goals.goals[i],
                    index: i,
                    onLongPress: () => _confirmDelete(context, goals.goals[i]),
                  ),
                  const SizedBox(height: 18),
                ],
                _MomentumCard(milestones: weekTotal, active: goals.goals.length),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Focus Pulse', style: _t(20, FontWeight.w800, _ink)),
                    Text('This Week',
                        style: _t(12, FontWeight.w700, _greenDeep)),
                  ],
                ),
                const SizedBox(height: 14),
                _FocusPulse(counts: week),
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

  /// Completed tasks per weekday for the current week, Monday first.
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
    final canPop = Navigator.of(context).canPop();
    return Row(
      children: [
        if (canPop)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: const Icon(Icons.arrow_back, color: _ink),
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
          color: HonestDonePalette.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: HonestDonePalette.border),
          boxShadow: const [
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
                        ? HonestDonePalette.amber
                        : HonestDonePalette.black,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isComplete
                        ? Icons.check_rounded
                        : Icons.flag_rounded,
                    size: 18,
                    color: isComplete
                        ? HonestDonePalette.black
                        : HonestDonePalette.amber,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    goal.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(17, FontWeight.w800, _ink),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isComplete
                        ? HonestDonePalette.black
                        : HonestDonePalette.amberSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${goal.progress}%',
                    style: _t(
                      12,
                      FontWeight.w800,
                      isComplete
                          ? HonestDonePalette.amber
                          : HonestDonePalette.amberDeep,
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
                style: _t(13, FontWeight.w400, _muted, h: 1.45),
              ),
            ],
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progressValue,
                minHeight: 6,
                backgroundColor: _track,
                valueColor: AlwaysStoppedAnimation(
                  isComplete ? HonestDonePalette.black : HonestDonePalette.amber,
                ),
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
                    color: HonestDonePalette.surfaceMuted,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${goal.completedTaskCount}/${goal.taskCount} tasks',
                    style: _t(11, FontWeight.w700, _ink),
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 12,
                  color: _faint,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Due ${_date(goal.targetDate)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(11, FontWeight.w600, _faint),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: _muted,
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
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: HonestDonePalette.black,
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
        children: [
          Text('Momentum is Building!',
              textAlign: TextAlign.center,
              style: _t(20, FontWeight.w800, Colors.white)),
          const SizedBox(height: 8),
          Text(
            'You have completed $milestones milestone${milestones == 1 ? '' : 's'} this\nweek. Consistency is your superpower.',
            textAlign: TextAlign.center,
            style: _t(13, FontWeight.w500, HonestDonePalette.faint, h: 1.45),
          ),
          const SizedBox(height: 18),
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: HonestDonePalette.amber.withValues(alpha: 0.14),
              border: Border.all(
                  color: HonestDonePalette.amber, width: 2),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$active',
                    style: _t(38, FontWeight.w800, HonestDonePalette.amber)),
                Text('ACTIVE\nGOALS',
                    textAlign: TextAlign.center,
                    style: _t(8, FontWeight.w700, Colors.white70,
                        h: 1.3, ls: 1.2)),
                ],
              ),
            ),
          ],
        ),
      );

  }
}

class _FocusPulse extends StatelessWidget {
  const _FocusPulse({required this.counts});

  final List<int> counts;

  @override
  Widget build(BuildContext context) {
    const names = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];
    final peak = counts.reduce(math.max);
    final peakIdx = peak == 0 ? -1 : counts.indexOf(peak);

    return Container(
      height: 190,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFECFB),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Column(
                children: [
                  SizedBox(
                    height: 14,
                    child: i == peakIdx
                        ? Text(names[i],
                            style: _t(9, FontWeight.w800, _greenDeep))
                        : null,
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: peak == 0
                            ? 0.15 + (i % 4) * 0.1
                            : math.max(0.12, counts[i] / peak),
                        child: Container(
                          width: 22,
                          decoration: BoxDecoration(
                            color: i == peakIdx
                                ? _green
                                : const Color(0xFFBBF7D0)
                                    .withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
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
