import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:personal_prod/components/coach_mascot.dart';
import 'package:personal_prod/components/honest_done_logo.dart';

TextStyle _t(double size, FontWeight w, Color c, {double? h, double? ls}) =>
    GoogleFonts.outfit(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
      letterSpacing: ls,
    );

/// Validation result for one Spark early-exit reflection answer.
class ReflectionValidation {
  const ReflectionValidation({
    required this.charCount,
    required this.hasMinChars,
    required this.hasSpacedWords,
    required this.hasPunctuation,
    required this.noKeySpam,
  });

  static const int minChars = 200;
  static const int minWords = 25;
  static const int minPunctuation = 2;

  final int charCount;
  final bool hasMinChars;
  final bool hasSpacedWords;
  final bool hasPunctuation;
  final bool noKeySpam;

  bool get isValid =>
      hasMinChars && hasSpacedWords && hasPunctuation && noKeySpam;

  static ReflectionValidation evaluate(String raw) {
    final text = raw.trim();
    final charCount = text.length;
    final hasMinChars = charCount >= minChars;

    // Split on whitespace and keep tokens that contain at least one letter.
    final tokens = text
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final letterWords = tokens
        .where((w) => RegExp(r'[A-Za-z]').hasMatch(w))
        .toList();
    final spaceCount = RegExp(r'\s+').allMatches(text).length;
    final hasLongGibberishToken = tokens.any((w) => w.length > 35);
    final hasSpacedWords = letterWords.length >= minWords &&
        spaceCount >= (minWords - 1) &&
        !hasLongGibberishToken;

    // Require at least 2 sentence/clause punctuation marks.
    final punctuationCount = RegExp(r'[.,!?;:]').allMatches(text).length;
    final hasPunctuation = punctuationCount >= minPunctuation;

    // Reject key-mashing: 5+ identical characters in a row, too few distinct
    // letters, or repeating the same few words over and over.
    final hasRepeatedRun = RegExp(r'(.)\1{4,}').hasMatch(text);
    final distinctLetters = text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z]'), '')
        .split('')
        .toSet()
        .length;
    final normalizedWords = letterWords
        .map((w) => w.toLowerCase().replaceAll(RegExp(r'[^a-z]'), ''))
        .where((w) => w.isNotEmpty)
        .toList();
    final uniqueWordRatio = normalizedWords.isEmpty
        ? 0.0
        : normalizedWords.toSet().length / normalizedWords.length;

    final noKeySpam = !hasRepeatedRun &&
        distinctLetters >= 12 &&
        (normalizedWords.length < 10 || uniqueWordRatio >= 0.35);

    return ReflectionValidation(
      charCount: charCount,
      hasMinChars: hasMinChars,
      hasSpacedWords: hasSpacedWords,
      hasPunctuation: hasPunctuation,
      noKeySpam: noKeySpam,
    );
  }
}

/// Blocks paste / bulk text insertion so the user must genuinely type their
/// reflection rather than pasting a prepared paragraph.
class _NoPasteInputFormatter extends TextInputFormatter {
  _NoPasteInputFormatter({required this.onPasteBlocked});

  static const int _maxSingleInsert = 6;
  final VoidCallback onPasteBlocked;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final added = newValue.text.length - oldValue.text.length;
    if (added > _maxSingleInsert) {
      onPasteBlocked();
      return oldValue;
    }
    return newValue;
  }
}

/// Spark coach early-exit accountability check.
///
/// Requires the user to thoughtfully answer 2 reflection questions (each >= 200
/// characters, with real spaced words, punctuation, no key-spam, and no
/// copy-paste) before ending a focus session early.
class SparkExitCheckSheet extends StatefulWidget {
  const SparkExitCheckSheet({
    super.key,
    required this.sessionTitle,
    required this.remainingLabel,
  });

  final String sessionTitle;
  final String remainingLabel;

  /// Returns `true` only if the user completes both reflection questions.
  static Future<bool> show(
    BuildContext context, {
    required String sessionTitle,
    required String remainingLabel,
  }) async {
    final p = context.hd;
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: p.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => SparkExitCheckSheet(
        sessionTitle: sessionTitle,
        remainingLabel: remainingLabel,
      ),
    );
    return result == true;
  }

  @override
  State<SparkExitCheckSheet> createState() => _SparkExitCheckSheetState();
}

class _SparkExitCheckSheetState extends State<SparkExitCheckSheet> {
  final _q1Controller = TextEditingController();
  final _q2Controller = TextEditingController();
  bool _pasteBlockedNotice = false;

  @override
  void dispose() {
    _q1Controller.dispose();
    _q2Controller.dispose();
    super.dispose();
  }

  void _onPasteBlocked() {
    if (!mounted) return;
    setState(() => _pasteBlockedNotice = true);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final v1 = ReflectionValidation.evaluate(_q1Controller.text);
    final v2 = ReflectionValidation.evaluate(_q2Controller.text);
    final canFinish = v1.isValid && v2.isValid;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        minChildSize: 0.65,
        maxChildSize: 0.96,
        builder: (context, scrollController) {
          return Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                  children: [
                    Row(
                      children: [
                        const CoachMascot(coachId: 'spark', size: 46),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SPARK HONEST CHECK',
                                style: _t(10, FontWeight.w800, p.amberDeep,
                                    ls: 1.2),
                              ),
                              Text(
                                'Stopping ${widget.remainingLabel} early?',
                                style: _t(19, FontWeight.w800, p.ink),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Before Spark lets you finish "${widget.sessionTitle}" early, '
                      'answer both reflection questions honestly. Each answer must be '
                      'at least 200 characters with real spaced words and punctuation. '
                      'Copy-pasting is disabled.',
                      style: _t(13, FontWeight.w400, p.muted, h: 1.45),
                    ),
                    if (_pasteBlockedNotice) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC2626).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color:
                                const Color(0xFFDC2626).withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.block_rounded,
                              size: 16,
                              color: Color(0xFFDC2626),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Copy-paste is not allowed. Type your reflection in your own words.',
                                style: _t(
                                  12,
                                  FontWeight.w700,
                                  const Color(0xFFDC2626),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    _ReflectionQuestionField(
                      number: 1,
                      question:
                          'Why are you ending this focus session early, and what pulled your attention away?',
                      hint:
                          'Explain honestly what happened, what distracted you or changed your plan, and whether it could wait...',
                      controller: _q1Controller,
                      validation: v1,
                      onChanged: () => setState(() {}),
                      onPasteBlocked: _onPasteBlocked,
                    ),
                    const SizedBox(height: 16),
                    _ReflectionQuestionField(
                      number: 2,
                      question:
                          'What concrete progress did you make so far, and what is your exact next step to finish?',
                      hint:
                          'Describe specifically what you completed during this block and the exact next action you will take...',
                      controller: _q2Controller,
                      validation: v2,
                      onChanged: () => setState(() {}),
                      onPasteBlocked: _onPasteBlocked,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: p.card,
                                foregroundColor: p.ink,
                                side: BorderSide(color: p.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () => Navigator.of(context).pop(false),
                              child: Text(
                                'KEEP FOCUSING',
                                style: _t(12, FontWeight.w800, p.ink, ls: 0.8),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: p.amber,
                                foregroundColor: HonestDonePalette.black,
                                disabledBackgroundColor:
                                    p.amber.withValues(alpha: 0.35),
                                disabledForegroundColor:
                                    HonestDonePalette.black
                                        .withValues(alpha: 0.45),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: canFinish
                                  ? () => Navigator.of(context).pop(true)
                                  : null,
                              child: Text(
                                'FINISH EARLY',
                                style: _t(
                                  12,
                                  FontWeight.w800,
                                  HonestDonePalette.black,
                                  ls: 0.8,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReflectionQuestionField extends StatelessWidget {
  const _ReflectionQuestionField({
    required this.number,
    required this.question,
    required this.hint,
    required this.controller,
    required this.validation,
    required this.onChanged,
    required this.onPasteBlocked,
  });

  final int number;
  final String question;
  final String hint;
  final TextEditingController controller;
  final ReflectionValidation validation;
  final VoidCallback onChanged;
  final VoidCallback onPasteBlocked;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    const okColor = Color(0xFF16A34A);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: validation.isValid ? okColor.withValues(alpha: 0.55) : p.border,
          width: validation.isValid ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: validation.isValid
                      ? okColor.withValues(alpha: 0.14)
                      : p.amberSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'QUESTION $number OF 2',
                  style: _t(
                    10,
                    FontWeight.w800,
                    validation.isValid ? okColor : p.amberDeep,
                    ls: 0.8,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${validation.charCount} / ${ReflectionValidation.minChars}',
                style: _t(
                  11,
                  FontWeight.w800,
                  validation.hasMinChars ? okColor : p.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(question, style: _t(14, FontWeight.w700, p.ink, h: 1.35)),
          const SizedBox(height: 10),
          Actions(
            actions: <Type, Action<Intent>>{
              PasteTextIntent: CallbackAction<PasteTextIntent>(
                onInvoke: (_) {
                  onPasteBlocked();
                  return null;
                },
              ),
            },
            child: TextField(
              controller: controller,
              minLines: 4,
              maxLines: 7,
              enableInteractiveSelection: false,
              contextMenuBuilder: null,
              enableSuggestions: false,
              autocorrect: false,
              inputFormatters: [
                _NoPasteInputFormatter(onPasteBlocked: onPasteBlocked),
              ],
              onChanged: (_) => onChanged(),
              style: _t(13, FontWeight.w400, p.ink, h: 1.45),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: _t(12, FontWeight.w400, p.faint, h: 1.4),
                filled: true,
                fillColor: p.bg,
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: p.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: p.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: p.amber, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _RulePill(label: '200+ chars', met: validation.hasMinChars),
              _RulePill(label: 'Spaced words', met: validation.hasSpacedWords),
              _RulePill(label: 'Punctuation', met: validation.hasPunctuation),
              _RulePill(label: 'No key-spam', met: validation.noKeySpam),
            ],
          ),
        ],
      ),
    );
  }
}

class _RulePill extends StatelessWidget {
  const _RulePill({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    const okColor = Color(0xFF16A34A);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: met ? okColor.withValues(alpha: 0.12) : p.surfaceMuted,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 12,
            color: met ? okColor : p.faint,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: _t(10, FontWeight.w700, met ? okColor : p.muted),
          ),
        ],
      ),
    );
  }
}
