import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/confetti_overlay.dart';
import 'package:personal_prod/components/task_actions.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/state/goals_provider.dart';
import 'package:personal_prod/state/insights_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';
import 'package:personal_prod/theme/colors.dart';
import 'package:personal_prod/theme/spacing.dart';
import 'package:personal_prod/theme/surfaces.dart';

/// Dedicated multiple-choice page for the questions attached to one task.
class QuestionsPage extends StatefulWidget {
  const QuestionsPage({super.key, required this.task});

  final Task task;

  @override
  State<QuestionsPage> createState() => _QuestionsPageState();
}

class _QuestionsPageState extends State<QuestionsPage> {
  late final Future<List<Question>> _questionsFuture;
  final Map<String, String> _answers = <String, String>{};
  bool _submitting = false;
  bool _submitted = false;
  String? _error;

  bool get _locked => !widget.task.isCompleted && isFutureTask(widget.task);

  @override
  void initState() {
    super.initState();
    _questionsFuture = _locked
        ? Future.value(const <Question>[])
        : context.read<TasksProvider>().questionsFor(widget.task.id);
  }

  Future<void> _submit(List<Question> questions) async {
    if (_locked) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    final tasks = context.read<TasksProvider>();
    final result = await tasks.submitQuizAnswers(
      widget.task.id,
      questions,
      Map<String, String>.unmodifiable(_answers),
    );
    if (!mounted) return;

    setState(() {
      _submitting = false;
      _submitted = result.passed;
      if (!result.saved) {
        _error = result.errorMessage ??
            'Could not save your answers. Please try again.';
      } else if (result.needsMoreWork) {
        _error =
            'Need to do more (${result.scorePct}% · ${result.correctCount}/${result.totalCount}). Score at least 50% to complete this task.';
      }
    });

    await context.read<InsightsProvider>().refresh();
    if (result.passed && mounted) {
      await context.read<GoalsProvider>().refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (_locked) {
      return Scaffold(
        backgroundColor: colors.bgPage,
        appBar: AppBar(title: const Text('Questions')),
        body: const _MessageState(
          icon: Icons.lock_outline_rounded,
          title: 'Task locked',
          message:
              'This task is scheduled for a future day and cannot be accessed yet.',
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.bgPage,
      appBar: AppBar(title: const Text('Questions')),
      body: Stack(
        children: [
          FutureBuilder<List<Question>>(
        future: _questionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _MessageState(
              icon: Icons.cloud_off_outlined,
              title: 'Could not load questions',
              message: 'Check your connection and try opening this page again.',
            );
          }

          final questions = snapshot.data ?? const <Question>[];
          if (questions.isEmpty) {
            return _MessageState(
              icon: Icons.quiz_outlined,
              title: 'No questions yet',
              message: 'This task does not have a quiz attached.',
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.layoutMargin),
                  children: [
                    Text(
                      widget.task.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.spaceXs),
                    Text(
                      _submitted
                          ? 'Your answers are saved and this task is complete.'
                          : 'Choose one answer for every question, then submit.',
                      style: TextStyle(color: colors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.spaceLg),
                    for (var index = 0; index < questions.length; index++)
                      _QuestionCard(
                        number: index + 1,
                        question: questions[index],
                        selectedOptionId: _answers[questions[index].id],
                        enabled: !_submitting && !_submitted,
                        onSelect: (optionId) => setState(() {
                          _answers[questions[index].id] = optionId;
                        }),
                      ),
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.spaceSm),
                      Text(_error!, style: TextStyle(color: colors.dangerText)),
                    ],
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.layoutMargin,
                    AppSpacing.spaceSm,
                    AppSpacing.layoutMargin,
                    AppSpacing.spaceMd,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _submitting
                          ? null
                          : _submitted
                          ? () => Navigator.of(context).pop(true)
                          : _answers.length == questions.length
                          ? () => _submit(questions)
                          : null,
                      child: _submitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_submitted ? 'Done' : 'Submit answers'),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      ConfettiOverlay(active: _submitted),
        ],
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.number,
    required this.question,
    required this.selectedOptionId,
    required this.enabled,
    required this.onSelect,
  });

  final int number;
  final Question question;
  final String? selectedOptionId;
  final bool enabled;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.spaceMd),
      padding: const EdgeInsets.all(AppSpacing.spaceMd),
      decoration: BoxDecoration(
        color: colors.bgSurface,
        borderRadius: AppRadii.lgAll,
        boxShadow: AppShadows.cardBorder(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$number. ${question.text}',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.spaceSm),
          for (final option in question.options)
            _AnswerOption(
              option: option,
              selected: option.id == selectedOptionId,
              enabled: enabled,
              onTap: () => onSelect(option.id),
            ),
        ],
      ),
    );
  }
}

class _AnswerOption extends StatelessWidget {
  const _AnswerOption({
    required this.option,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final QuestionOption option;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.spaceXs),
      child: Material(
        color: selected ? colors.accentSubtle : colors.bgRaised,
        borderRadius: AppRadii.mdAll,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: AppRadii.mdAll,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.spaceSm,
              vertical: AppSpacing.spaceXs,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadii.mdAll,
              border: Border.all(
                color: selected ? colors.accentSolid : colors.borderDefault,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected ? colors.accentSolid : colors.textMuted,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.spaceSm),
                Expanded(
                  child: Text(
                    option.text,
                    style: TextStyle(color: colors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.layoutMargin),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: colors.textMuted),
            const SizedBox(height: AppSpacing.spaceMd),
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.spaceXs),
            Text(
              message,
              style: TextStyle(color: colors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
