import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/coach_mascot.dart';
import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/components/task_actions.dart';
import 'package:personal_prod/l10n/app_strings.dart';
import 'package:personal_prod/models/models.dart';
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

/// One goal in detail. Pushed as a full route, so the home bottom navigation
/// is not shown. The goal is looked up again by id so progress stays live.
class GoalDetailPage extends StatelessWidget {
  const GoalDetailPage({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final live = context.watch<GoalsProvider>().goals.firstWhere(
      (g) => g.id == goal.id,
      orElse: () => goal,
    );
    final goalTasks = context
        .watch<TasksProvider>()
        .tasks
        .where((task) => task.goalId == live.id)
        .toList()
      ..sort((a, b) => a.scheduleTime.compareTo(b.scheduleTime));

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            const _Header(),
            const SizedBox(height: 22),
            Text(live.name, style: _t(26, FontWeight.w800, p.ink, h: 1.15)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                CoachBadge(coachId: live.coachType),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: p.surfaceMuted,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule_rounded, size: 13, color: p.muted),
                      const SizedBox(width: 4),
                      Text(
                        'Daily · ${live.preferredTaskTime}',
                        style: _t(11, FontWeight.w700, p.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (live.description.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 3,
                        decoration: BoxDecoration(
                          color: p.amber,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.s.descriptionLabel,
                              style: _t(10, FontWeight.w700, p.faint, ls: 1.0),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              live.description,
                              style: _t(14, FontWeight.w400, p.inkSoft,
                                  h: 1.55),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
            ],
            _ProgressCard(goal: live, tasks: goalTasks),
            const SizedBox(height: 18),
            _GoalTasksSection(tasks: goalTasks),
            const SizedBox(height: 18),
            _AiPlanSection(goal: live),
          ],
        ),
      ),
    );
  }
}

/// Remembers the last PDF/DOCX file attached per goal during this session so
/// reopening the goal detail page continues showing the study document.
final Map<String, ({String name, int size})> _attachedMaterialByGoal = {};

class _GoalTasksSection extends StatelessWidget {
  const _GoalTasksSection({required this.tasks});
  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final provider = context.watch<TasksProvider>();

    final attempted = tasks.where((t) => t.hasQuizAttempt).toList();
    final totalCorrect =
        attempted.fold<int>(0, (sum, t) => sum + t.quizCorrect);
    final totalQuestions =
        attempted.fold<int>(0, (sum, t) => sum + t.quizTotal);
    final avgPct = totalQuestions > 0
        ? ((totalCorrect * 100) / totalQuestions).round()
        : 0;
    final needsReviewCount =
        attempted.where((t) => t.quizNeedsMoreWork).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'TASKS & HONEST CHECKS',
                style: _t(10, FontWeight.w800, p.amberDeep, ls: 1.1),
              ),
              const Spacer(),
              Text(
                '${tasks.length} ${context.s.tasksWord}',
                style: _t(11, FontWeight.w700, p.muted),
              ),
            ],
          ),
          if (attempted.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: p.surfaceMuted,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.border),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        size: 15,
                        color: avgPct >= 50
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFDC2626),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$avgPct% accuracy',
                        style: _t(12, FontWeight.w800, p.ink),
                      ),
                    ],
                  ),
                  Text(
                    '$totalCorrect/$totalQuestions correct',
                    style: _t(12, FontWeight.w600, p.muted),
                  ),
                  if (needsReviewCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$needsReviewCount need review',
                        style: _t(10, FontWeight.w800, const Color(0xFFDC2626)),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (tasks.isEmpty)
            Text(
              'No tasks generated for this goal yet. Attach a PDF/DOCX below or generate your plan.',
              style: _t(13, FontWeight.w400, p.muted, h: 1.4),
            )
          else
            for (var i = 0; i < tasks.length; i++) ...[
              _GoalTaskRow(
                task: tasks[i],
                pending: provider.isPending(tasks[i].id),
              ),
              if (i < tasks.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _GoalTaskRow extends StatelessWidget {
  const _GoalTaskRow({required this.task, required this.pending});

  final Task task;
  final bool pending;

  static String _shortDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final local = dt.toLocal();
    final now = DateTime.now();
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      return 'Today';
    }
    return '${months[local.month - 1]} ${local.day}';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final done = task.isCompleted;
    final locked = !done && isFutureTask(task);
    final needsReview = !done && task.quizNeedsMoreWork;
    const passColor = Color(0xFF16A34A);
    const failColor = Color(0xFFDC2626);

    return PressScale(
      onTap: (pending || locked)
          ? null
          : () => toggleTask(context, task, !done),
      pressedScale: 0.98,
      child: Opacity(
        opacity: locked ? 0.65 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: done ? p.surfaceMuted : p.bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: needsReview
                  ? failColor.withValues(alpha: 0.45)
                  : done
                      ? p.border
                      : (locked ? p.border : p.amberBorder),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: done ? p.amber : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: done
                        ? p.amber
                        : needsReview
                            ? failColor
                            : (locked ? p.faint : p.ink),
                    width: 1.6,
                  ),
                ),
                child: done
                    ? const Icon(Icons.check_rounded,
                        size: 15, color: HonestDonePalette.black)
                    : needsReview
                        ? const Icon(Icons.priority_high_rounded,
                            size: 15, color: failColor)
                        : locked
                            ? Icon(Icons.lock_outline_rounded,
                                size: 14, color: p.faint)
                            : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _t(
                        14,
                        FontWeight.w700,
                        (done || locked) ? p.muted : p.ink,
                      ).copyWith(
                        decoration:
                            done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _shortDate(task.scheduleTime),
                          style: _t(11, FontWeight.w600, p.faint),
                        ),
                        if (task.hasQuizAttempt)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: (needsReview ? failColor : passColor)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              needsReview
                                  ? '${task.quizScorePct}% · ${task.quizCorrect}/${task.quizTotal} · Retry'
                                  : '${task.quizScorePct}% · ${task.quizCorrect}/${task.quizTotal}',
                              style: _t(
                                10,
                                FontWeight.w800,
                                needsReview ? failColor : passColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: done
                      ? p.amberSoft
                      : needsReview
                          ? failColor.withValues(alpha: 0.14)
                          : (locked ? p.surfaceMuted : p.amber),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  done
                      ? 'Done'
                      : needsReview
                          ? 'Retry'
                          : (locked ? 'Locked' : 'Quiz'),
                  style: _t(
                    11,
                    FontWeight.w800,
                    done
                        ? p.amberDeep
                        : needsReview
                            ? failColor
                            : (locked ? p.muted : HonestDonePalette.black),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AiPlanSection extends StatefulWidget {
  const _AiPlanSection({required this.goal});

  final Goal goal;

  @override
  State<_AiPlanSection> createState() => _AiPlanSectionState();
}

class _AiPlanSectionState extends State<_AiPlanSection> {
  static const _maxFileBytes = 10 * 1024 * 1024;

  PlatformFile? _file;
  bool _isGenerating = false;

  Future<void> _pickMaterial() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'docx'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final picked = result.files.first;
    if (picked.size > _maxFileBytes) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File must be 10 MB or smaller.')),
      );
      return;
    }
    setState(() => _file = picked);
    _attachedMaterialByGoal[widget.goal.id] = (
      name: picked.name,
      size: picked.size,
    );
  }

  Future<void> _generate() async {
    setState(() => _isGenerating = true);
    final tasks = context.read<TasksProvider>();
    final goals = context.read<GoalsProvider>();
    final success = await tasks.generateForGoal(
      widget.goal,
      filePath: _file?.path,
      fileBytes: _file?.bytes,
      fileName: _file?.name,
    );
    if (!mounted) return;
    if (success) {
      await goals.refresh();
    }
    if (!mounted) return;
    setState(() => _isGenerating = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Generated AI tasks & quizzes and saved them to your account.'
              : tasks.error ?? 'Could not generate tasks for this goal.',
        ),
      ),
    );
  }

  static String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final file = _file;
    final remembered = _attachedMaterialByGoal[widget.goal.id];
    final shownName = file?.name ?? remembered?.name;
    final shownSize = file?.size ?? remembered?.size;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.s.studyMaterialLabel,
            style: _t(10, FontWeight.w700, p.faint, ls: 1.0),
          ),
          const SizedBox(height: 6),
          Text(
            context.s.studyMaterialHint,
            style: _t(13, FontWeight.w400, p.muted, h: 1.45),
          ),
          const SizedBox(height: 14),
          if (shownName == null)
            PressScale(
              onTap: _isGenerating ? null : _pickMaterial,
              pressedScale: 0.98,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: p.bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.upload_file_rounded, size: 20, color: p.ink),
                    const SizedBox(width: 8),
                    Text(
                      context.s.attachFile,
                      style: _t(13, FontWeight.w700, p.ink),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.amberSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.amberBorder),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.picture_as_pdf_rounded,
                    size: 20,
                    color: p.amberDeep,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shownName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _t(13, FontWeight.w700, p.ink),
                        ),
                        if (shownSize != null)
                          Text(
                            _formatSize(shownSize),
                            style: _t(11, FontWeight.w600, p.muted),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _isGenerating
                        ? null
                        : () => setState(() {
                              _file = null;
                              _attachedMaterialByGoal.remove(widget.goal.id);
                            }),
                    icon: Icon(Icons.close_rounded, size: 18, color: p.ink),
                    tooltip: 'Remove file',
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: p.amber,
              foregroundColor: HonestDonePalette.black,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: p.isDark
                    ? BorderSide.none
                    : const BorderSide(
                        color: HonestDonePalette.black,
                        width: 1.2,
                      ),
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
                : const Icon(
                    Icons.auto_awesome_rounded,
                    color: HonestDonePalette.black,
                  ),
            label: Text(
              _isGenerating
                  ? context.s.generatingTasks
                  : context.s.generateTasksQuizzes,
              style: _t(14, FontWeight.w800, HonestDonePalette.black),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return Row(
      children: [
        PressScale(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: p.surfaceMuted,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            child: Icon(Icons.arrow_back_rounded, size: 19, color: p.ink),
          ),
        ),
        const SizedBox(width: 12),
        const HonestDoneBrand(logoSize: 30, fontSize: 17),
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.goal, required this.tasks});
  final Goal goal;
  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final completedCount = tasks.where((task) => task.isCompleted).length;
    final totalCount = tasks.isEmpty ? goal.taskCount : tasks.length;
    final pct = totalCount == 0
        ? goal.progress.clamp(0, 100)
        : (completedCount * 100 ~/ totalCount).clamp(0, 100);
    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.s.goalProgressLabel,
                  style: _t(10, FontWeight.w700, HonestDonePalette.faint,
                      ls: 1.0),
                ),
                const SizedBox(height: 6),
                Text(
                  context.s.completedTasksSummary(
                    tasks.isEmpty ? goal.completedTaskCount : completedCount,
                    totalCount,
                  ),
                  style: _t(15, FontWeight.w700, Colors.white, h: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 60,
            height: 60,
            child: CustomPaint(
              painter: _Ring(pct / 100, p.amber),
              child: Center(
                child:
                    Text('$pct%', style: _t(13, FontWeight.w800, Colors.white)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ring extends CustomPainter {
  _Ring(this.value, this.accentColor);
  final double value;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 6.5;
    final rect = (Offset.zero & size).deflate(w / 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = Colors.white.withValues(alpha: 0.16),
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
        ..color = accentColor,
    );
  }

  @override
  bool shouldRepaint(_Ring old) =>
      old.value != value || old.accentColor != accentColor;
}
