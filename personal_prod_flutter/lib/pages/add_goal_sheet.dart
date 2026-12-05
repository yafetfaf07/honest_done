import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/coach_mascot.dart';
import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/l10n/app_strings.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/goals_provider.dart';

const _bg = HonestDonePalette.bg;
const _ink = HonestDonePalette.black;
const _muted = HonestDonePalette.muted;
const _faint = HonestDonePalette.faint;
const _accent = HonestDonePalette.amber;
const _accentDeep = HonestDonePalette.amberDeep;
const _border = HonestDonePalette.border;

TextStyle _t(double size, FontWeight w, Color c, {double? h, double? ls}) =>
    GoogleFonts.outfit(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
      letterSpacing: ls,
    );

/// Two-step "new goal" modal.
///
/// Step 1 collects the title, description and target date. Step 2 accepts an
/// optional file. `POST /api/v1/goal/create` only stores name, description and
/// target date and there is no upload endpoint yet, so the chosen file is held
/// on the device and not sent. When an upload endpoint exists, send
/// [_file] right after `goals.create` succeeds.
///
/// Resolves to `true` when a goal was created.
class AddGoalSheet extends StatefulWidget {
  const AddGoalSheet({super.key, this.existingGoal});

  final Goal? existingGoal;

  static Future<bool?> show(BuildContext context, {Goal? existingGoal}) {
    final p = context.hd;
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: p.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddGoalSheet(existingGoal: existingGoal),
    );
  }

  @override
  State<AddGoalSheet> createState() => _AddGoalSheetState();
}

class _AddGoalSheetState extends State<AddGoalSheet> {
  static const _totalSteps = 2;

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();

  int _step = 0;
  DateTime? _targetDate;
  TimeOfDay _preferredTime = const TimeOfDay(hour: 18, minute: 0);
  bool _dateError = false;
  PlatformFile? _file;
  bool _submitting = false;

  bool get _isEditing => widget.existingGoal != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingGoal;
    if (existing != null) {
      _name.text = existing.name;
      _description.text = existing.description;
      _targetDate = existing.targetDate;
      _preferredTime = _parseTime(existing.preferredTaskTime);
    }
  }

  static TimeOfDay _parseTime(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length == 2) {
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null && h >= 0 && h < 24 && m >= 0 && m < 60) {
        return TimeOfDay(hour: h, minute: m);
      }
    }
    return const TimeOfDay(hour: 18, minute: 0);
  }

  String get _preferredTimeHHMM =>
      '${_preferredTime.hour.toString().padLeft(2, '0')}:${_preferredTime.minute.toString().padLeft(2, '0')}';

  Future<void> _pickPreferredTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _preferredTime,
      helpText: 'Daily time to complete tasks',
    );
    if (picked != null) {
      setState(() => _preferredTime = picked);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? today,
      firstDate: today,
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'When do you want to be done?',
    );
    if (picked != null) {
      setState(() {
        _targetDate = picked;
        _dateError = false;
      });
    }
  }

  void _next() {
    final valid = _formKey.currentState?.validate() ?? false;
    setState(() => _dateError = _targetDate == null);
    if (!valid || _targetDate == null) return;
    FocusScope.of(context).unfocus();
    if (_isEditing) {
      _saveEdit();
      return;
    }
    setState(() => _step = 1);
  }

  Future<void> _saveEdit() async {
    setState(() => _submitting = true);
    final goals = context.read<GoalsProvider>();
    final ok = await goals.update(
      goalId: widget.existingGoal!.id,
      name: _name.text.trim(),
      description: _description.text.trim(),
      targetDate: _targetDate!,
      preferredTaskTime: _preferredTimeHHMM,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(goals.error ?? 'Could not update that goal.')),
    );
  }

  static const _maxFileBytes = 10 * 1024 * 1024;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'docx'],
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
  }

  Future<void> _create() async {
    setState(() => _submitting = true);
    final goals = context.read<GoalsProvider>();
    final created = await goals.create(
      name: _name.text.trim(),
      description: _description.text.trim(),
      targetDate: _targetDate!,
      preferredTaskTime: _preferredTimeHHMM,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (created != null) {
      Navigator.of(context).pop(true);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(goals.error ?? 'Could not create that goal.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD1D5DB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            if (!_isEditing) ...[
              const SizedBox(height: 16),
              _StepBar(step: _step, total: _totalSteps),
            ],
            const SizedBox(height: 22),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _step == 0 ? _detailsStep() : _fileStep(),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _field(BuildContext context, String label, {String? hint}) {
    final p = context.hd;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: true,
      filled: true,
      fillColor: p.card,
      labelStyle: _t(14, FontWeight.w500, p.faint),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
        borderSide: BorderSide(color: p.amber, width: 1.8),
      ),
    );
  }

  Widget _detailsStep() {
    final p = context.hd;
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('step-details'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
              _isEditing ? 'Edit goal' : context.s.setDestination,
              style: _t(26, FontWeight.w800, p.ink, h: 1.15)),
          const SizedBox(height: 8),
          Text(
            _isEditing
                ? 'Update your goal details, target date, or preferred daily task time.'
                : context.s.setDestinationSub,
            style: _t(14, FontWeight.w400, p.muted, h: 1.4),
          ),
          if (!_isEditing) ...[
            const SizedBox(height: 14),
            Builder(
              builder: (context) {
                final coach = coachInfoFromId(
                  context.watch<AuthProvider>().user?.coachType,
                );
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    children: [
                      CoachMascot(coachId: coach.id, size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Coach: ${coach.name} · ${coach.difficulty}',
                              style: _t(13, FontWeight.w800, p.ink),
                            ),
                            Text(
                              coach.pressureLabel,
                              style: _t(11, FontWeight.w500, p.muted),
                            ),
                          ],
                        ),
                      ),
                      PressScale(
                        onTap: () => CoachPickerSheet.show(context),
                        child: Text(
                          'Change',
                          style: _t(12, FontWeight.w800, p.amberDeep),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 20),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            decoration: _field(context, context.s.goalTitleField),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Give the goal a name.' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _description,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: _field(context, context.s.goalDescField),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(10),
            child: InputDecorator(
              decoration: _field(context, context.s.targetDateField).copyWith(
                suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                errorText: _dateError ? 'Pick a target date.' : null,
              ),
              child: Text(
                _targetDate == null ? context.s.selectDate : _fmt(_targetDate!),
                style: _t(15, FontWeight.w500,
                    _targetDate == null ? p.faint : p.ink),
              ),
            ),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: _pickPreferredTime,
            borderRadius: BorderRadius.circular(10),
            child: InputDecorator(
              decoration: _field(context, 'Daily Task Time').copyWith(
                suffixIcon: const Icon(Icons.schedule_rounded, size: 18),
              ),
              child: Text(
                _preferredTime.format(context),
                style: _t(15, FontWeight.w500, p.ink),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Align(
            alignment: Alignment.centerRight,
            child: PressScale(
              onTap: _submitting ? null : _next,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p.isDark ? p.amber : HonestDonePalette.black,
                  foregroundColor:
                      p.isDark ? HonestDonePalette.black : Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _submitting ? null : _next,
                child: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _isEditing ? 'Save Changes' : context.s.nextStep,
                        style: _t(
                          15,
                          FontWeight.w700,
                          p.isDark ? HonestDonePalette.black : Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fileStep() {
    final p = context.hd;
    final file = _file;
    return Column(
      key: const ValueKey('step-file'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.s.addResources,
            style: _t(26, FontWeight.w800, p.ink, h: 1.15)),
        const SizedBox(height: 8),
        Text(
          'Attach a syllabus, plan or reference document for\n"${_name.text.trim()}". This step is optional.',
          style: _t(14, FontWeight.w400, p.muted, h: 1.4),
        ),
        const SizedBox(height: 20),
        InkWell(
          onTap: _submitting ? null : _pickFile,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: p.amber.withValues(alpha: 0.7), width: 1.5),
            ),
            child: Column(
              children: [
                Icon(Icons.cloud_upload_outlined,
                    size: 38, color: p.amberDeep),
                const SizedBox(height: 10),
                Text(context.s.tapUploadFile,
                    style: _t(15, FontWeight.w700, p.ink)),
                const SizedBox(height: 4),
                Text('PDF or DOCX · Max 10 MB',
                    style: _t(12, FontWeight.w500, p.faint)),
              ],
            ),
          ),
        ),
        if (file != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Icon(Icons.insert_drive_file_outlined, color: p.amberDeep),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(file.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _t(14, FontWeight.w700, p.ink)),
                      Text(_size(file.size),
                          style: _t(11, FontWeight.w500, p.faint)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _file = null),
                  icon: Icon(Icons.close, size: 20, color: p.ink),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        Row(
          children: [
            TextButton(
              onPressed: _submitting ? null : () => setState(() => _step = 0),
              child: Text(context.s.back, style: _t(14, FontWeight.w700, p.muted)),
            ),
            const Spacer(),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.amber,
                foregroundColor: HonestDonePalette.black,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: p.isDark
                      ? BorderSide.none
                      : const BorderSide(
                          color: HonestDonePalette.black, width: 1.2),
                ),
              ),
              onPressed: _submitting ? null : _create,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: HonestDonePalette.black),
                    )
                  : Text(
                      file == null
                          ? context.s.skipAndCreate
                          : context.s.createGoal,
                      style: _t(15, FontWeight.w800, HonestDonePalette.black)),
            ),
          ],
        ),
      ],
    );
  }

  static String _size(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
  }

  static String _fmt(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }
}

class _StepBar extends StatelessWidget {
  const _StepBar({required this.step, required this.total});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final pct = (((step + 1) / total) * 100).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(context.s.stepOf(step + 1, total),
                  style: _t(12, FontWeight.w800, p.ink)),
              Text(context.s.pctComplete(pct),
                  style: _t(12, FontWeight.w800, p.ink)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (step + 1) / total,
              minHeight: 6,
              backgroundColor: p.track,
              valueColor: AlwaysStoppedAnimation(p.amber),
            ),
          ),
        ],
      ),
    );
  }
}
