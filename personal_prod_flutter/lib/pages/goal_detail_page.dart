import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/pages/focus_page.dart';
import 'package:personal_prod/state/goals_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';

const _bg = HonestDonePalette.bg;
const _ink = HonestDonePalette.black;
const _muted = HonestDonePalette.muted;
const _faint = HonestDonePalette.faint;
const _green = HonestDonePalette.amber;
const _greenDeep = HonestDonePalette.amberDeep;
const _blue = HonestDonePalette.black;

TextStyle _t(double size, FontWeight w, Color c, {double? h}) =>
    GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
    );

/// One goal in detail. Pushed as a full route, so the home bottom navigation
/// is not shown. The goal is looked up again by id so progress stays live.
class GoalDetailPage extends StatelessWidget {
  const GoalDetailPage({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final live = context.watch<GoalsProvider>().goals.firstWhere(
      (g) => g.id == goal.id,
      orElse: () => goal,
    );
    final goalTasks = context
        .watch<TasksProvider>()
        .tasks
        .where((task) => task.goalId == live.id)
        .toList();
    final tasks = goalTasks.where((task) => !task.isCompleted).toList()
      ..sort((a, b) => a.scheduleTime.compareTo(b.scheduleTime));
    final next = tasks.isEmpty ? null : tasks.first;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  const _Header(),
                  const SizedBox(height: 22),
                  Row(
                    children: const [
                      _Tag(
                        'Goal Focus',
                        HonestDonePalette.surfaceMuted,
                        HonestDonePalette.black,
                      ),
                      SizedBox(width: 8),
                      _Tag(
                        'Deep Work',
                        HonestDonePalette.amberSoft,
                        HonestDonePalette.amberDeep,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(live.name, style: _t(26, FontWeight.w800, _ink)),
                  const SizedBox(height: 10),
                  _SessionMeta(next: next),
                  const SizedBox(height: 18),
                  if (live.description.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: HonestDonePalette.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: HonestDonePalette.border),
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              width: 3,
                              decoration: BoxDecoration(
                                color: HonestDonePalette.amber,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'DESCRIPTION',
                                    style: _t(10, FontWeight.w700, _faint)
                                        .copyWith(letterSpacing: 1.0),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    live.description,
                                    style: _t(
                                      14,
                                      FontWeight.w400,
                                      HonestDonePalette.charcoal,
                                      h: 1.55,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Resources', style: _t(20, FontWeight.w800, _ink)),
                      Text('Add New', style: _t(12, FontWeight.w700, _blue)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // No resources endpoint exists yet; these are sample rows.
                  const _Resource(
                    icon: Icons.picture_as_pdf,
                    iconColor: Color(0xFFDC2626),
                    title: 'hooks_cheatsheet.pdf',
                    sub: '2.4 MB • PDF Document',
                  ),
                  const SizedBox(height: 12),
                  const _Resource(
                    icon: Icons.play_circle_fill,
                    iconColor: _ink,
                    title: 'Advanced Hooks Intro',
                    sub: '15:42 • YouTube',
                  ),
                  const SizedBox(height: 20),
                  _ProgressCard(goal: live, tasks: goalTasks),
                  const SizedBox(height: 16),
                  _GenerateTasksButton(goal: live),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: PressScale(
                pressedScale: 0.97,
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: HonestDonePalette.black,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => FocusPage(
                          title: live.name,
                          goalId: live.id,
                          minutes: 60,
                        ),
                      ),
                    ),
                    icon: const Icon(
                      Icons.play_arrow_rounded,
                      color: HonestDonePalette.amber,
                    ),
                    label: Text(
                      'Start Session',
                      style: _t(16, FontWeight.w800, Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GenerateTasksButton extends StatefulWidget {
  const _GenerateTasksButton({required this.goal});

  final Goal goal;

  @override
  State<_GenerateTasksButton> createState() => _GenerateTasksButtonState();
}

class _GenerateTasksButtonState extends State<_GenerateTasksButton> {
  bool _isGenerating = false;

  Future<void> _generate() async {
    setState(() => _isGenerating = true);
    final tasks = context.read<TasksProvider>();
    final success = await tasks.generateForGoal(widget.goal);
    if (!mounted) return;
    setState(() => _isGenerating = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Generated 5 demo tasks with local multiple-choice quizzes.'
              : tasks.error ?? 'Could not generate tasks for this goal.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: HonestDonePalette.amber,
        foregroundColor: HonestDonePalette.black,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: HonestDonePalette.black, width: 1.2),
        ),
      ),
      onPressed: _isGenerating ? null : _generate,
      icon: _isGenerating
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: HonestDonePalette.black,
              ),
            )
          : const Icon(Icons.auto_awesome, color: HonestDonePalette.black),
      label: Text(
        _isGenerating ? 'Generating...' : 'Generate 5 demo tasks & quizzes',
        style: _t(14, FontWeight.w800, HonestDonePalette.black),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        PressScale(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: HonestDonePalette.surfaceMuted,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: HonestDonePalette.border),
            ),
            child: const Icon(Icons.arrow_back_rounded, size: 19, color: _ink),
          ),
        ),
        const SizedBox(width: 12),
        const HonestDoneBrand(logoSize: 30, fontSize: 17),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.bg, this.fg);
  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(text, style: _t(11, FontWeight.w700, fg)),
  );
}

class _SessionMeta extends StatelessWidget {
  const _SessionMeta({required this.next});
  final Task? next;

  static String _fmt(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m ${d.hour >= 12 ? 'PM' : 'AM'}';
  }

  @override
  Widget build(BuildContext context) {
    const minutes = 60;
    final start = next?.scheduleTime.toLocal();
    final range = start == null
        ? 'Not scheduled'
        : '${_fmt(start)} - ${_fmt(start.add(const Duration(minutes: minutes)))}';

    return Wrap(
      spacing: 18,
      runSpacing: 6,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.schedule, size: 16, color: _ink),
            const SizedBox(width: 6),
            Text(range, style: _t(13, FontWeight.w600, _ink)),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.timer_outlined, size: 16, color: _ink),
            const SizedBox(width: 6),
            Text('$minutes min session', style: _t(13, FontWeight.w600, _ink)),
          ],
        ),
      ],
    );
  }
}

class _Resource extends StatelessWidget {
  const _Resource({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.sub,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12111827),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _t(14, FontWeight.w700, _ink)),
                const SizedBox(height: 3),
                Text(sub, style: _t(11, FontWeight.w500, _faint)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.goal, required this.tasks});
  final Goal goal;
  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final completedCount = tasks.where((task) => task.isCompleted).length;
    final totalCount = tasks.isEmpty ? goal.taskCount : tasks.length;
    final pct = totalCount == 0
        ? goal.progress.clamp(0, 100)
        : (completedCount * 100 ~/ totalCount).clamp(0, 100);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFE4E6FB),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Today's Progress", style: _t(20, FontWeight.w800, _ink)),
                const SizedBox(height: 6),
                Text(
                  "You've completed ${tasks.isEmpty ? goal.completedTaskCount : completedCount}/$totalCount tasks.",
                  style: _t(13, FontWeight.w400, _muted),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 64,
            height: 64,
            child: CustomPaint(
              painter: _Ring(pct / 100),
              child: Center(
                child: Text('$pct%', style: _t(13, FontWeight.w800, _ink)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ring extends CustomPainter {
  _Ring(this.value);
  final double value;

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
        ..color = Colors.white.withValues(alpha: 0.7),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..color = _green,
    );
  }

  @override
  bool shouldRepaint(_Ring old) => old.value != value;
}
