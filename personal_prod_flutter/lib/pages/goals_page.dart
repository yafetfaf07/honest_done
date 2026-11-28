import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/state_views.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/pages/add_goal_sheet.dart';
import 'package:personal_prod/pages/goal_detail_page.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/goals_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';

const _bg = Color(0xFFF7F5FF);
const _ink = Color(0xFF111827);
const _muted = Color(0xFF4B5563);
const _faint = Color(0xFF6B7280);
const _green = Color(0xFF22C55E);
const _greenDeep = Color(0xFF166534);
const _greenSoft = Color(0xFFDCFCE7);
const _blue = Color(0xFF3B82F6);
const _blueSoft = Color(0xFFDBEAFE);
const _track = Color(0xFFE5E7EB);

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
    final name = (context.watch<AuthProvider>().user?.name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .first;

    final week = _weekCounts(tasks);
    final weekTotal = week.fold<int>(0, (a, b) => a + b);

    return Scaffold(
      backgroundColor: _bg,
      floatingActionButton: FloatingActionButton(
        backgroundColor: _green,
        foregroundColor: _greenDeep,
        shape: const CircleBorder(),
        onPressed: () => _openAdd(context),
        child: const Icon(Icons.add, size: 28),
      ),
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
        const CircleAvatar(
          radius: 16,
          backgroundColor: _greenSoft,
          child: Icon(Icons.person, size: 18, color: _greenDeep),
        ),
        const SizedBox(width: 10),
        Text('FocusForge', style: _t(20, FontWeight.w800, _greenDeep)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFE8E4F8),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.local_fire_department,
                  size: 16, color: Color(0xFFF97316)),
              const SizedBox(width: 4),
              Text('12', style: _t(13, FontWeight.w800, _ink)),
            ],
          ),
        ),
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
    final green = index.isEven;
    final solid = green ? _green : _blue;
    final soft = green ? _greenSoft : _blueSoft;
    final chipText = green ? _greenDeep : const Color(0xFF1E40AF);
    final icon = green ? Icons.code : Icons.terminal;

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => GoalDetailPage(goal: goal)),
      ),
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14111827),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: soft.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: chipText),
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: soft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('${goal.progress}%',
                          style: _t(11, FontWeight.w800, chipText)),
                    ),
                    const SizedBox(height: 6),
                    Text(_date(goal.targetDate),
                        style: _t(11, FontWeight.w600, _faint)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(goal.name, style: _t(22, FontWeight.w800, _ink)),
            if (goal.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(goal.description,
                  style: _t(14, FontWeight.w400, _muted, h: 1.45)),
            ],
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (goal.progress / 100).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: _track,
                valueColor: AlwaysStoppedAnimation(solid),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 12, color: _faint),
                const SizedBox(width: 6),
                Text('Target: ${_monthYear(goal.targetDate)}',
                    style: _t(11, FontWeight.w600, _faint)),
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF15803D), Color(0xFF14532D)],
          ),
        ),
        child: Column(
          children: [
            Text('Momentum is Building!',
                textAlign: TextAlign.center,
                style: _t(21, FontWeight.w800, Colors.white)),
            const SizedBox(height: 10),
            Text(
              'You have completed $milestones milestone${milestones == 1 ? '' : 's'} this\nweek. Consistency is your superpower.',
              textAlign: TextAlign.center,
              style: _t(13, FontWeight.w500, const Color(0xFF86EFAC), h: 1.45),
            ),
            const SizedBox(height: 22),
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.1),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2), width: 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('$active', style: _t(42, FontWeight.w800, Colors.white)),
                  Text('ACTIVE\nGOALS',
                      textAlign: TextAlign.center,
                      style: _t(8, FontWeight.w700, Colors.white70,
                          h: 1.3, ls: 1.2)),
                ],
              ),
            ),
          ],
        ),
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
