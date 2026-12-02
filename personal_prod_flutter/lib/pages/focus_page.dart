import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/api/api_exception.dart';
import 'package:personal_prod/api/api_service.dart';
import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/l10n/app_strings.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/state/insights_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';

const _bg = HonestDonePalette.bg;
const _ink = HonestDonePalette.black;
const _muted = HonestDonePalette.muted;
const _faint = HonestDonePalette.faint;
const _green = HonestDonePalette.amber;
const _greenDeep = HonestDonePalette.amberDeep;
const _border = HonestDonePalette.border;

TextStyle _t(double size, FontWeight w, Color c, {double? h, double? ls}) =>
    GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
      letterSpacing: ls,
    );

enum FocusState { idle, running, paused, finished }

/// Live focus session backed by `/api/v1/focus/*`. Used as the Focus tab and
/// pushed from a goal; when pushed it has no bottom navigation.
class FocusPage extends StatefulWidget {
  const FocusPage({
    super.key,
    this.title,
    this.goalId,
    this.taskId,
    this.minutes = 25,
  });

  /// Session title. Falls back to the next pending task, then a generic name.
  final String? title;
  final String? goalId;
  final String? taskId;
  final int minutes;

  @override
  State<FocusPage> createState() => _FocusPageState();
}

class _FocusPageState extends State<FocusPage> with WidgetsBindingObserver {
  FocusState _state = FocusState.idle;
  late int _total = widget.minutes * 60;
  late int _remaining = _total;
  String? _sessionId;
  String? _activeTitle;
  int _switchCount = 0;
  bool _busy = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _recoverActive());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _state == FocusState.running) {
      _switchCount++;
    }
  }

  Future<void> _recoverActive() async {
    if (!mounted) return;
    try {
      final active = await context.read<ApiService>().activeFocusSession();
      if (!mounted || active == null) return;
      _applyServerSession(active);
    } on ApiException {
      // Offline or unauthenticated; stay in local idle state.
    }
  }

  void _applyServerSession(FocusSession session) {
    final plannedSec = math.max(60, session.plannedMinutes * 60);
    final refNow = session.isPaused && session.pausedAt != null
        ? session.pausedAt!
        : DateTime.now();
    final elapsed =
        math.max(0, refNow.difference(session.startedAt).inSeconds - session.pausedSeconds);
    final rem = math.max(0, plannedSec - elapsed);

    setState(() {
      _sessionId = session.id;
      _activeTitle = session.title;
      _total = plannedSec;
      _remaining = rem;
      _switchCount = session.switchCount;
      _state = session.isPaused ? FocusState.paused : FocusState.running;
    });
    if (session.isRunning) {
      _startTicking();
    }
  }

  void _startTicking() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining <= 1) {
        _timer?.cancel();
        setState(() => _remaining = 0);
        unawaited(_finish());
        return;
      }
      setState(() => _remaining--);
    });
  }

  Future<void> _startOrResume(String resolvedTitle) async {
    if (_busy) return;
    final api = context.read<ApiService>();
    setState(() => _busy = true);

    try {
      if (_state == FocusState.paused && _sessionId != null) {
        final resumed = await api.resumeFocusSession(_sessionId!);
        if (!mounted) return;
        _applyServerSession(resumed);
      } else {
        final created = await api.startFocusSession(
          title: resolvedTitle,
          plannedMinutes: widget.minutes,
          goalId: widget.goalId,
          taskId: widget.taskId,
        );
        if (!mounted) return;
        _switchCount = 0;
        _applyServerSession(created);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pause() async {
    if (_busy || _sessionId == null) return;
    final api = context.read<ApiService>();
    _timer?.cancel();
    setState(() => _busy = true);

    try {
      final paused = await api.pauseFocusSession(_sessionId!);
      if (!mounted) return;
      _applyServerSession(paused);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      _startTicking();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finish() async {
    if (_busy) return;
    _timer?.cancel();

    var focusedMin = ((_total - _remaining) / 60).round();
    if (_sessionId != null) {
      setState(() => _busy = true);
      try {
        final finished = await context.read<ApiService>().finishFocusSession(
              _sessionId!,
              switchCount: _switchCount,
            );
        focusedMin = (finished.focusedSeconds / 60).round();
        if (mounted) {
          unawaited(context.read<InsightsProvider>().refresh());
        }
      } on ApiException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message)),
          );
        }
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Session finished — $focusedMin min focused.')),
    );
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _sessionId = null;
      _activeTitle = null;
      _switchCount = 0;
      _state = FocusState.idle;
      _total = widget.minutes * 60;
      _remaining = _total;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TasksProvider>();
    final insights = context.watch<InsightsProvider>().weekly;
    final title = _activeTitle ??
        widget.title ??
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

    final efficiency = insights != null &&
            (insights.deepWorkPct + insights.taskSwitchingPct + insights.idleTimePct) > 0
        ? '${insights.deepWorkPct}%'
        : '—';

    final p = context.hd;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(streak: insights?.streakDays ?? 0),
                    const SizedBox(height: 22),
                    Center(child: _StateChip(state: _state)),
                    const SizedBox(height: 16),
                    Text(title,
                        textAlign: TextAlign.center,
                        style: _t(24, FontWeight.w800, p.ink)),
                    const SizedBox(height: 8),
                    Text(
                      '"The secret of getting ahead is getting\nstarted."',
                      textAlign: TextAlign.center,
                      style: _t(13, FontWeight.w400, p.faint, h: 1.4)
                          .copyWith(fontStyle: FontStyle.italic),
                    ),
                    const SizedBox(height: 22),
                    Center(
                      child: SizedBox(
                        width: 250,
                        height: 250,
                        child: CustomPaint(
                          painter: _RingPainter(progress, p.track, p.amber),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_fmt(_remaining),
                                    style: _t(52, FontWeight.w800, p.ink)),
                                const SizedBox(height: 4),
                                Text(context.s.minutesRemaining,
                                    style: _t(10, FontWeight.w700, p.amberDeep,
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
                        Text(context.s.progress,
                            style: _t(13, FontWeight.w600, p.ink)),
                        Text('$pct%', style: _t(13, FontWeight.w800, p.amberDeep)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: p.track,
                        valueColor: AlwaysStoppedAnimation(p.amber),
                      ),
                    ),
                    const SizedBox(height: 22),
                    _PrimaryAction(
                      state: _state,
                      busy: _busy,
                      onStart: () => _startOrResume(title),
                      onPause: _pause,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 52,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.amber,
                          foregroundColor: HonestDonePalette.black,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed:
                            _busy || _state == FocusState.idle ? null : _finish,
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
                        Expanded(
                            child: _Stat(value: efficiency, label: 'EFFICIENCY')),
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
  const _Header({required this.streak});
  final int streak;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final canPop = Navigator.of(context).canPop();
    return Row(
      children: [
        if (canPop) ...[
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
              child: Icon(
                Icons.arrow_back_rounded,
                size: 19,
                color: p.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        const HonestDoneBrand(logoSize: 32, fontSize: 18),
      ],
    );
  }
}

class _StateChip extends StatelessWidget {
  const _StateChip({required this.state});
  final FocusState state;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final s = context.s;
    final label = switch (state) {
      FocusState.idle => s.stateReady,
      FocusState.running => s.stateFocusing,
      FocusState.paused => s.statePaused,
      FocusState.finished => s.stateComplete,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: state == FocusState.running ? p.amber : p.faint,
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: _t(10, FontWeight.w700, p.muted, ls: 1.4)),
        ],
      ),
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({
    required this.state,
    required this.busy,
    required this.onStart,
    required this.onPause,
  });

  final FocusState state;
  final bool busy;
  final VoidCallback onStart;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final s = context.s;
    final running = state == FocusState.running;
    final label = switch (state) {
      FocusState.idle => s.start,
      FocusState.running => s.pause,
      FocusState.paused => s.resume,
      FocusState.finished => s.restart,
    };
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          backgroundColor: p.card,
          foregroundColor: p.ink,
          side: BorderSide(color: p.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: busy ? null : (running ? onPause : onStart),
        icon: Icon(
            running ? Icons.pause_circle_outline : Icons.play_circle_outline,
            size: 18),
        label: Text(label, style: _t(13, FontWeight.w800, p.ink, ls: 1)),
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
    final p = context.hd;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: p.isDark ? p.card : (tint ?? p.card),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          Text(value, style: _t(18, FontWeight.w800, p.ink)),
          const SizedBox(height: 4),
          Text(label, style: _t(9, FontWeight.w700, p.faint, ls: 1.2)),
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
    final p = context.hd;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
                color: p.amberSoft, shape: BoxShape.circle),
            child: Icon(Icons.headphones, size: 16, color: p.amberDeep),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('NOW PLAYING',
                    style: _t(8, FontWeight.w700, p.faint, ls: 1.2)),
                Text('Learning $title',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(13, FontWeight.w800, p.ink)),
              ],
            ),
          ),
          Icon(Icons.music_note, size: 18, color: p.ink),
          const SizedBox(width: 14),
          Icon(Icons.settings, size: 18, color: p.ink),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress, this.trackColor, this.accentColor);
  final double progress;
  final Color trackColor;
  final Color accentColor;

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
        ..color = trackColor,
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
        ..color = accentColor,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.trackColor != trackColor ||
      old.accentColor != accentColor;
}
