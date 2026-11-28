import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/state/tasks_provider.dart';

const _bg = Color(0xFFF4F4FD);
const _ink = Color(0xFF111827);
const _muted = Color(0xFF4B5563);
const _faint = Color(0xFF6B7280);
const _green = Color(0xFF22C55E);
const _greenDeep = Color(0xFF166534);
const _border = Color(0xFFE5E7EB);

TextStyle _t(double size, FontWeight w, Color c, {double? h, double? ls}) =>
    GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
      letterSpacing: ls,
    );

enum FocusState { idle, running, paused, finished }

/// Live focus session. Used as the Focus tab and pushed from a goal; when
/// pushed it has no bottom navigation.
class FocusPage extends StatefulWidget {
  const FocusPage({super.key, this.title, this.minutes = 25});

  /// Session title. Falls back to the next pending task, then a generic name.
  final String? title;
  final int minutes;

  @override
  State<FocusPage> createState() => _FocusPageState();
}

class _FocusPageState extends State<FocusPage> {
  FocusState _state = FocusState.idle;
  late int _total = widget.minutes * 60;
  late int _remaining = _total;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    setState(() => _state = FocusState.running);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining <= 1) {
        _timer?.cancel();
        setState(() {
          _remaining = 0;
          _state = FocusState.finished;
        });
        return;
      }
      setState(() => _remaining--);
    });
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _state = FocusState.paused);
  }

  void _finish() {
    _timer?.cancel();
    final elapsedMin = ((_total - _remaining) / 60).round();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Session finished — $elapsedMin min focused.')),
    );
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _state = FocusState.idle;
      _remaining = _total;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TasksProvider>();
    final title = widget.title ??
        (tasks.upcoming.isEmpty ? 'Focus Session' : tasks.upcoming.first.title);

    final progress = _total == 0 ? 0.0 : (_total - _remaining) / _total;
    final pct = (progress * 100).round();

    final now = DateTime.now();
    final todayTasks = tasks.tasks.where((t) {
      final at = t.scheduleTime.toLocal();
      return at.year == now.year && at.month == now.month && at.day == now.day;
    }).toList();
    final doneToday = todayTasks.where((t) => t.isCompleted).length;

    final focusedSec = _total - _remaining;
    final focusedLabel = focusedSec >= 3600
        ? '${focusedSec ~/ 3600}h ${(focusedSec % 3600) ~/ 60}m'
        : '${focusedSec ~/ 60}m';

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Header(),
                    const SizedBox(height: 22),
                    Center(child: _StateChip(state: _state)),
                    const SizedBox(height: 16),
                    Text(title,
                        textAlign: TextAlign.center,
                        style: _t(24, FontWeight.w800, _ink)),
                    const SizedBox(height: 8),
                    Text(
                      '"The secret of getting ahead is getting\nstarted."',
                      textAlign: TextAlign.center,
                      style: _t(13, FontWeight.w400, _faint, h: 1.4)
                          .copyWith(fontStyle: FontStyle.italic),
                    ),
                    const SizedBox(height: 22),
                    Center(
                      child: SizedBox(
                        width: 250,
                        height: 250,
                        child: CustomPaint(
                          painter: _RingPainter(progress),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_fmt(_remaining),
                                    style: _t(52, FontWeight.w800, _ink)),
                                const SizedBox(height: 4),
                                Text('MINUTES REMAINING',
                                    style: _t(10, FontWeight.w700, _greenDeep,
                                        ls: 1.6)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Progress', style: _t(13, FontWeight.w600, _ink)),
                        Text('$pct%', style: _t(13, FontWeight.w800, _greenDeep)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: const Color(0xFFE0E7FF),
                        valueColor: const AlwaysStoppedAnimation(_green),
                      ),
                    ),
                    const SizedBox(height: 22),
                    _PrimaryAction(state: _state, onStart: _start, onPause: _pause),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _greenDeep,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: _state == FocusState.idle ? null : _finish,
                        icon: const Icon(Icons.check_circle, size: 18),
                        label: Text('FINISH',
                            style: _t(13, FontWeight.w800, Colors.white, ls: 1)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                            child: _Stat(
                                value: focusedLabel, label: "TODAY'S FOCUS")),
                        const SizedBox(width: 12),
                        // No efficiency metric exists in the backend yet.
                        const Expanded(
                            child: _Stat(value: '92%', label: 'EFFICIENCY')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _Stat(
                            value: '$doneToday/${todayTasks.length}',
                            label: 'SESSIONS',
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Rank is not tracked yet.
                        const Expanded(
                          child: _Stat(
                            value: 'LVL 4',
                            label: 'RANK',
                            tint: Color(0xFFD4EBE4),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            _NowPlaying(title: title),
          ],
        ),
      ),
    );
  }

  static String _fmt(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _greenDeep,
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Icon(Icons.timer_outlined, size: 18, color: Colors.white),
        ),
        const SizedBox(width: 10),
        Text('FocusForge', style: _t(20, FontWeight.w800, _greenDeep)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFE5E7FB),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.local_fire_department,
                  size: 15, color: _greenDeep),
              const SizedBox(width: 4),
              Text('12', style: _t(12, FontWeight.w800, _ink)),
            ],
          ),
        ),
      ],
    );
  }
}

class _StateChip extends StatelessWidget {
  const _StateChip({required this.state});
  final FocusState state;

  @override
  Widget build(BuildContext context) {
    final label = switch (state) {
      FocusState.idle => 'READY',
      FocusState.running => 'FOCUSING',
      FocusState.paused => 'PAUSED',
      FocusState.finished => 'COMPLETE',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: state == FocusState.running ? _greenDeep : _faint,
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: _t(10, FontWeight.w700, _muted, ls: 1.4)),
        ],
      ),
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({
    required this.state,
    required this.onStart,
    required this.onPause,
  });

  final FocusState state;
  final VoidCallback onStart;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final running = state == FocusState.running;
    final label = switch (state) {
      FocusState.idle => 'START',
      FocusState.running => 'PAUSE',
      FocusState.paused => 'RESUME',
      FocusState.finished => 'RESTART',
    };
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: _ink,
          side: const BorderSide(color: _border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: running ? onPause : onStart,
        icon: Icon(running ? Icons.pause_circle_outline : Icons.play_circle_outline,
            size: 18),
        label: Text(label, style: _t(13, FontWeight.w800, _ink, ls: 1)),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.tint});

  final String value;
  final String label;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: tint ?? Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tint == null ? _border : Colors.transparent),
      ),
      child: Column(
        children: [
          Text(value, style: _t(18, FontWeight.w800, _ink)),
          const SizedBox(height: 4),
          Text(label, style: _t(9, FontWeight.w700, _faint, ls: 1.2)),
        ],
      ),
    );
  }
}

class _NowPlaying extends StatelessWidget {
  const _NowPlaying({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
                color: Color(0xFFE5E7FB), shape: BoxShape.circle),
            child: const Icon(Icons.headphones, size: 16, color: _greenDeep),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('NOW PLAYING',
                    style: _t(8, FontWeight.w700, _faint, ls: 1.2)),
                Text('Learning $title',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(13, FontWeight.w800, _ink)),
              ],
            ),
          ),
          const Icon(Icons.music_note, size: 18, color: _ink),
          const SizedBox(width: 14),
          const Icon(Icons.settings, size: 18, color: _ink),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 5.0;
    final rect = (Offset.zero & size).deflate(w);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = const Color(0xFFE0E7FF),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..color = _green,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
