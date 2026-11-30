import 'package:flutter/material.dart';

import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/theme/colors.dart';
import 'package:personal_prod/theme/spacing.dart';

/// Runs the questions attached to a task.
///
/// `GET /api/v1/question/getQuestion/:taskId` returns the quiz for a task, which
/// was previously unreachable from the UI.
class QuizSheet extends StatefulWidget {
  const QuizSheet({
    super.key,
    required this.taskId,
    required this.questions,
    required this.onSubmit,
  });

  final String taskId;
  final List<Question> questions;
  final Future<bool> Function(
    String taskId,
    List<Question> questions,
    Map<String, String> answers,
  )
  onSubmit;

  @override
  State<QuizSheet> createState() => _QuizSheetState();
}

class _QuizSheetState extends State<QuizSheet> {
  /// Chosen option id per question, keyed by question id.
  final Map<String, String> _answers = <String, String>{};
  bool _submitting = false;
  bool _submitted = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    final success = await widget.onSubmit(
      widget.taskId,
      widget.questions,
      Map<String, String>.unmodifiable(_answers),
    );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _submitted = success;
      if (!success) _error = 'Could not save your answers. Please try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.layoutMargin),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _submitted ? 'Task completed' : 'Quick check',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: 'Close',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.spaceMd),
              for (final question in widget.questions)
                _QuestionCard(
                  question: question,
                  selected: _answers[question.id],
                  enabled: !_submitting && !_submitted,
                  onSelect: (optionId) => setState(() {
                    _answers[question.id] = optionId;
                  }),
                ),
              const SizedBox(height: AppSpacing.spaceLg),
              if (_submitted)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.spaceMd),
                  child: Text(
                    'Your answers were saved. This task is now complete.',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: colors.successText,
                    ),
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.spaceMd),
                  child: Text(
                    _error!,
                    style: TextStyle(color: colors.dangerText),
                  ),
                ),
              FilledButton(
                onPressed: _submitting
                    ? null
                    : _submitted
                    ? () => Navigator.of(context).pop(true)
                    : _answers.length == widget.questions.length
                    ? _submit
                    : null,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_submitted ? 'Done' : 'Submit answers'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.selected,
    required this.enabled,
    required this.onSelect,
  });

  final Question question;
  final String? selected;
  final bool enabled;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question.text,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.spaceSm),
          for (final option in question.options)
            _OptionRow(
              option: option,
              selected: option.id == selected,
              onTap: enabled ? () => onSelect(option.id) : null,
            ),
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final QuestionOption option;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final Color background;
    final Color border;
    if (selected) {
      background = colors.accentSubtle;
      border = colors.accentSolid;
    } else {
      background = colors.bgSurface;
      border = colors.borderDefault;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.spaceXs),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.spaceMd,
            vertical: AppSpacing.spaceMd,
          ),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 20,
                color: selected ? colors.accentSolid : colors.textMuted,
              ),
              const SizedBox(width: AppSpacing.spaceMd),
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
    );
  }
}
