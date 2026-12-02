import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/components/honest_done_logo.dart';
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
  const AddGoalSheet({super.key});

  static Future<bool?> show(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const AddGoalSheet(),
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
  bool _dateError = false;
  PlatformFile? _file;
  bool _submitting = false;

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
    setState(() => _step = 1);
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'doc', 'docx', 'txt', 'png', 'jpg', 'jpeg'],
    );
    if (result == null || result.files.isEmpty) return;
    setState(() => _file = result.files.first);
  }

  Future<void> _create() async {
    setState(() => _submitting = true);
    final goals = context.read<GoalsProvider>();
    final ok = await goals.create(
      name: _name.text.trim(),
      description: _description.text.trim(),
      targetDate: _targetDate!,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (ok) {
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
            const SizedBox(height: 16),
            _StepBar(step: _step, total: _totalSteps),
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

  InputDecoration _field(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        alignLabelWithHint: true,
        filled: true,
        fillColor: Colors.white,
        labelStyle: _t(14, FontWeight.w500, _faint),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _accent, width: 1.8),
        ),
      );

  Widget _detailsStep() {
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('step-details'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Set your destination',
              style: _t(26, FontWeight.w800, _ink, h: 1.15)),
          const SizedBox(height: 8),
          Text(
            'Clear goals are the first step to real\nmomentum. What are you getting done?',
            style: _t(14, FontWeight.w400, _muted, h: 1.4),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            decoration: _field('Goal Title'),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Give the goal a name.' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _description,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: _field('How will you achieve this?'),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(14),
            child: InputDecorator(
              decoration: _field('Target date').copyWith(
                suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                errorText: _dateError ? 'Pick a target date.' : null,
              ),
              child: Text(
                _targetDate == null ? 'Select a date' : _fmt(_targetDate!),
                style: _t(15, FontWeight.w500,
                    _targetDate == null ? _faint : _ink),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Align(
            alignment: Alignment.centerRight,
            child: PressScale(
              onTap: _next,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _ink,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _next,
                child: Text('Next Step',
                    style: _t(15, FontWeight.w700, Colors.white)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fileStep() {
    final file = _file;
    return Column(
      key: const ValueKey('step-file'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Add your resources',
            style: _t(26, FontWeight.w800, _ink, h: 1.15)),
        const SizedBox(height: 8),
        Text(
          'Attach a syllabus, plan or reference document for\n"${_name.text.trim()}". This step is optional.',
          style: _t(14, FontWeight.w400, _muted, h: 1.4),
        ),
        const SizedBox(height: 20),
        InkWell(
          onTap: _submitting ? null : _pickFile,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: _accent.withValues(alpha: 0.7), width: 1.5),
            ),
            child: Column(
              children: [
                const Icon(Icons.cloud_upload_outlined,
                    size: 38, color: _accentDeep),
                const SizedBox(height: 10),
                Text('Tap to upload a file',
                    style: _t(15, FontWeight.w700, _ink)),
                const SizedBox(height: 4),
                Text('PDF, DOC, TXT, PNG or JPG',
                    style: _t(12, FontWeight.w500, _faint)),
              ],
            ),
          ),
        ),
        if (file != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border),
            ),
            child: Row(
              children: [
                const Icon(Icons.insert_drive_file_outlined,
                    color: _accentDeep),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(file.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _t(14, FontWeight.w700, _ink)),
                      Text(_size(file.size),
                          style: _t(11, FontWeight.w500, _faint)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _file = null),
                  icon: const Icon(Icons.close, size: 20),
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
              child: Text('Back', style: _t(14, FontWeight.w700, _muted)),
            ),
            const Spacer(),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: _ink,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: _ink, width: 1.2),
                ),
              ),
              onPressed: _submitting ? null : _create,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: _ink),
                    )
                  : Text(file == null ? 'Skip & Create' : 'Create Goal',
                      style: _t(15, FontWeight.w800, _ink)),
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
    final pct = (((step + 1) / total) * 100).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Step ${step + 1} of $total',
                  style: _t(12, FontWeight.w800, _ink)),
              Text('$pct% Complete', style: _t(12, FontWeight.w800, _ink)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (step + 1) / total,
              minHeight: 6,
              backgroundColor: HonestDonePalette.track,
              valueColor: const AlwaysStoppedAnimation(_accent),
            ),
          ),
        ],
      ),
    );
  }
}
