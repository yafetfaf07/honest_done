import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/models/models.dart';

/// Full-screen task verification quiz pushed when completing a task that has
/// attached questions.
class QuizPage extends StatefulWidget {
  const QuizPage({
    super.key,
    required this.taskId,
    required this.taskTitle,
    required this.questions,
    required this.onSubmit,
  });

  final String taskId;
  final String taskTitle;
  final List<Question> questions;
  final Future<bool> Function(
    String taskId,
    List<Question> questions,
    Map<String, String> answers,
  )
  onSubmit;

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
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

  TextStyle _t(double size, FontWeight w, Color c, {double? h, double? ls}) =>
      GoogleFonts.outfit(
        fontSize: size,
        fontWeight: w,
        color: c,
        height: h,
        letterSpacing: ls,
      );

  @override
  Widget build(BuildContext context) {
    final total = widget.questions.length;
    final answered = _answers.length;
    final progress = total == 0 ? 1.0 : answered / total;

    return Scaffold(
      backgroundColor: HonestDonePalette.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  PressScale(
                    onTap: () => Navigator.of(context).pop(_submitted),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: HonestDonePalette.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: HonestDonePalette.border),
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        size: 19,
                        color: HonestDonePalette.black,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _submitted ? 'VERIFIED' : 'HONEST CHECK',
                          style: _t(
                            10,
                            FontWeight.w700,
                            HonestDonePalette.amberDeep,
                            ls: 1.0,
                          ),
                        ),
                        Text(
                          widget.taskTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _t(
                            16,
                            FontWeight.w800,
                            HonestDonePalette.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: HonestDonePalette.card,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: HonestDonePalette.border),
                    ),
                    child: Text(
                      '$answered/$total',
                      style: _t(12, FontWeight.w800, HonestDonePalette.black),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 5,
                  backgroundColor: HonestDonePalette.track,
                  valueColor: const AlwaysStoppedAnimation(
                    HonestDonePalette.amber,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                children: [
                  for (var i = 0; i < widget.questions.length; i++)
                    _QuestionCard(
                      index: i + 1,
                      question: widget.questions[i],
                      selected: _answers[widget.questions[i].id],
                      enabled: !_submitting && !_submitted,
                      onSelect: (optionId) => setState(() {
                        _answers[widget.questions[i].id] = optionId;
                      }),
                    ),
                  if (_submitted)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: HonestDonePalette.amberSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: HonestDonePalette.amberBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            color: HonestDonePalette.amberDeep,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Your answers were saved. This task is now complete.',
                              style: _t(
                                13,
                                FontWeight.w700,
                                HonestDonePalette.black,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _error!,
                        style: _t(
                          13,
                          FontWeight.w600,
                          const Color(0xFFC33029),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _submitted
                        ? HonestDonePalette.amber
                        : HonestDonePalette.black,
                    foregroundColor: _submitted
                        ? HonestDonePalette.black
                        : Colors.white,
                    disabledBackgroundColor: HonestDonePalette.track,
                    disabledForegroundColor: HonestDonePalette.faint,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _submitting
                      ? null
                      : _submitted
                          ? () => Navigator.of(context).pop(true)
                          : answered == total
                              ? _submit
                              : null,
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _submitted ? 'Done' : 'Submit Answers',
                          style: _t(
                            15,
                            FontWeight.w800,
                            _submitted
                                ? HonestDonePalette.black
                                : (answered == total
                                    ? Colors.white
                                    : HonestDonePalette.faint),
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

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.index,
    required this.question,
    required this.selected,
    required this.enabled,
    required this.onSelect,
  });

  final int index;
  final Question question;
  final String? selected;
  final bool enabled;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HonestDonePalette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HonestDonePalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'QUESTION $index',
            style: GoogleFonts.outfit(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: HonestDonePalette.muted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            question.text,
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: HonestDonePalette.black,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: PressScale(
        onTap: onTap,
        pressedScale: 0.98,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: selected
                ? HonestDonePalette.amberSoft
                : HonestDonePalette.bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? HonestDonePalette.amber
                  : HonestDonePalette.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected
                    ? HonestDonePalette.black
                    : HonestDonePalette.faint,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  option.text,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: HonestDonePalette.black,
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
