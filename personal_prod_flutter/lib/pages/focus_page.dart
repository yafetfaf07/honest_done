import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/api/api_exception.dart';
import 'package:personal_prod/api/api_service.dart';
import 'package:personal_prod/components/coach_mascot.dart';
import 'package:personal_prod/components/honest_done_logo.dart';
import 'package:personal_prod/components/spark_exit_check_sheet.dart';
import 'package:personal_prod/l10n/app_strings.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/services/focus_blocker_service.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/insights_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';

TextStyle _t(double size, FontWeight w, Color c, {double? h, double? ls}) =>
    GoogleFonts.outfit(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
      letterSpacing: ls,
    );

enum FocusState { idle, running, paused, finished }

/// Live focus session backed by `/api/v1/focus/*` with customizable duration
/// and Android on-device Focus Shield for TikTok, Instagram, and YouTube.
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
  static const List<int> _presetMinutes = [15, 25, 45, 60];

  FocusState _state = FocusState.idle;
  late int _selectedMinutes = widget.minutes.clamp(5, 180);
  late int _total = _selectedMinutes * 60;
  late int _remaining = _total;
  String? _sessionId;
  String? _activeTitle;
  int _switchCount = 0;
  bool _busy = false;
  Timer? _timer;

  // Distraction shield toggles (all on by default).
  bool _blockTikTok = true;
  bool _blockInstagram = true;
  bool _blockYouTube = true;
  BlockerPermissions _permissions =
      const BlockerPermissions(usageAccess: false, overlay: false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshPermissions();
      _recoverActive();
    });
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
    } else if (state == AppLifecycleState.resumed) {
      unawaited(_refreshPermissions());
    }
  }

  List<String> get _blockedPackages => [
        if (_blockTikTok) ...FocusBlockerService.tiktokPackages,
        if (_blockInstagram) ...FocusBlockerService.instagramPackages,
        if (_blockYouTube) ...FocusBlockerService.youtubePackages,
      ];

  Future<void> _refreshPermissions() async {
    final perms = await FocusBlockerService.hasPermissions();
    if (!mounted) return;
    setState(() => _permissions = perms);
  }

  Future<void> _recoverActive() async {
    if (!mounted) return;
    try {
      final active = await context.read<ApiService>().activeFocusSession();
      if (!mounted || active == null) return;
      _applyServerSession(active);
      if (active.isRunning) {
        await _syncShield(active.title, active: true);
      }
    } on ApiException {
      // Offline or unauthenticated; stay in local idle state.
    }
  }

  void _applyServerSession(FocusSession session) {
    final plannedSec = math.max(60, session.plannedMinutes * 60);
    final refNow = session.isPaused && session.pausedAt != null
        ? session.pausedAt!
        : DateTime.now();
    final elapsed = math.max(
      0,
      refNow.difference(session.startedAt).inSeconds - session.pausedSeconds,
    );
    final rem = math.max(0, plannedSec - elapsed);

    setState(() {
      _sessionId = session.id;
      _activeTitle = session.title;
      _selectedMinutes = session.plannedMinutes.clamp(5, 180);
      _total = plannedSec;
      _remaining = rem;
      _switchCount = session.switchCount;
      _state = session.isPaused ? FocusState.paused : FocusState.running;
    });
    if (session.isRunning) {
      _startTicking();
    }
  }

  void _selectDuration(int minutes) {
    if (_state != FocusState.idle) return;
    final clamped = minutes.clamp(5, 180);
    setState(() {
      _selectedMinutes = clamped;
      _total = clamped * 60;
      _remaining = _total;
    });
  }

  Future<void> _openCustomDurationSheet() async {
    if (_state != FocusState.idle) return;
    var tempMinutes = _selectedMinutes;
    final p = context.hd;

    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: p.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Custom Focus Time',
                      style: _t(18, FontWeight.w800, p.ink),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _StepButton(
                          icon: Icons.remove_rounded,
                          onTap: () => setModalState(
                            () => tempMinutes = (tempMinutes - 5).clamp(5, 180),
                          ),
                        ),
                        SizedBox(
                          width: 132,
                          child: Text(
                            '$tempMinutes min',
                            textAlign: TextAlign.center,
                            style: _t(30, FontWeight.w800, p.ink),
                          ),
                        ),
                        _StepButton(
                          icon: Icons.add_rounded,
                          onTap: () => setModalState(
                            () => tempMinutes = (tempMinutes + 5).clamp(5, 180),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: p.amber,
                        inactiveTrackColor: p.track,
                        thumbColor: p.amber,
                        overlayColor: p.amber.withValues(alpha: 0.16),
                      ),
                      child: Slider(
                        min: 5,
                        max: 180,
                        divisions: 35,
                        value: tempMinutes.toDouble(),
                        onChanged: (v) =>
                            setModalState(() => tempMinutes = v.round()),
                      ),
                    ),
                    const SizedBox(height: 14),
                    PressScale(
                      onTap: () => Navigator.of(sheetCtx).pop(tempMinutes),
                      pressedScale: 0.97,
                      child: Container(
                        width: double.infinity,
                        height: 50,
                        decoration: BoxDecoration(
                          color: p.amber,
                          borderRadius: BorderRadius.circular(10),
                          border: p.isDark
                              ? null
                              : Border.all(
                                  color: HonestDonePalette.black,
                                  width: 1.4,
                                ),
                        ),
                        child: Center(
                          child: Text(
                            'Set $tempMinutes minutes',
                            style: _t(
                              15,
                              FontWeight.w800,
                              HonestDonePalette.black,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (picked != null) {
      _selectDuration(picked);
    }
  }

  /// Play-Store-compliant disclosure before sending the user to Android
  /// Usage Access / Overlay settings. Returns `true` if the session should proceed.
  Future<bool> _ensureShieldPermissionsOrProceed() async {
    if (!FocusBlockerService.isSupported || _blockedPackages.isEmpty) {
      return true;
    }
    await _refreshPermissions();
    if (_permissions.allGranted || !mounted) return true;

    final p = context.hd;
    final proceed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> recheck() async {
              final fresh = await FocusBlockerService.hasPermissions();
              if (!mounted) return;
              setState(() => _permissions = fresh);
              setModalState(() {});
              if (fresh.allGranted && sheetCtx.mounted) {
                Navigator.of(sheetCtx).pop(true);
              }
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: p.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Enable Focus Shield',
                      style: _t(20, FontWeight.w800, p.ink),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'To block TikTok, Instagram, and YouTube during focus sessions, '
                      'Honest Done checks which app is on screen while your timer is '
                      'running and shows a shield overlay. This runs 100% on your '
                      'device — no app usage data is ever stored or sent to any server.',
                      style: _t(13, FontWeight.w400, p.muted, h: 1.45),
                    ),
                    const SizedBox(height: 16),
                    _PermissionRow(
                      title: 'Usage Access',
                      subtitle: 'Detects when a blocked app is opened',
                      granted: _permissions.usageAccess,
                      onGrant: () async {
                        await FocusBlockerService.openUsageAccessSettings();
                        await Future<void>.delayed(
                          const Duration(milliseconds: 400),
                        );
                        await recheck();
                      },
                    ),
                    const SizedBox(height: 10),
                    _PermissionRow(
                      title: 'Display Over Apps',
                      subtitle: 'Shows the Honest Done shield screen',
                      granted: _permissions.overlay,
                      onGrant: () async {
                        await FocusBlockerService.openOverlaySettings();
                        await Future<void>.delayed(
                          const Duration(milliseconds: 400),
                        );
                        await recheck();
                      },
                    ),
                    const SizedBox(height: 18),
                    PressScale(
                      onTap: () => Navigator.of(sheetCtx).pop(true),
                      pressedScale: 0.97,
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: p.amber,
                          borderRadius: BorderRadius.circular(10),
                          border: p.isDark
                              ? null
                              : Border.all(
                                  color: HonestDonePalette.black,
                                  width: 1.4,
                                ),
                        ),
                        child: Center(
                          child: Text(
                            _permissions.allGranted
                                ? 'Start Focus Session'
                                : 'Start Without Shield',
                            style: _t(
                              14,
                              FontWeight.w800,
                              HonestDonePalette.black,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    await _refreshPermissions();
    return proceed == true;
  }

  Future<void> _syncShield(String title, {required bool active}) async {
    if (!FocusBlockerService.isSupported) return;
    if (!active || _blockedPackages.isEmpty) {
      await FocusBlockerService.stopBlocking();
      return;
    }
    await _refreshPermissions();
    if (_permissions.allGranted) {
      await FocusBlockerService.startBlocking(
        packages: _blockedPackages,
        sessionTitle: title,
      );
    }
  }

  void _startTicking() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining <= 1) {
        _timer?.cancel();
        setState(() => _remaining = 0);
        unawaited(_finish(bypassCoachGate: true));
        return;
      }
      setState(() => _remaining--);
    });
  }

  CoachInfo _currentCoach({required bool listen}) {
    final auth = listen
        ? context.watch<AuthProvider>()
        : context.read<AuthProvider>();
    return coachInfoFromId(auth.user?.coachType);
  }

  bool _isGrindLocked(CoachInfo coach) =>
      coach.type == CoachType.grind &&
      _state != FocusState.idle &&
      _remaining > 0;

  void _showGrindLockedNotice() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Grind won\'t let you slip — complete the timer to unlock.',
          ),
        ),
      );
  }

  Future<void> _requestFinish(String resolvedTitle) async {
    if (_busy || _state == FocusState.idle) return;
    final coach = _currentCoach(listen: false);

    // Timer already completed naturally: finish immediately for all coaches.
    if (_remaining <= 0) {
      await _finish(bypassCoachGate: true);
      return;
    }

    switch (coach.type) {
      case CoachType.sunny:
        await _finish(bypassCoachGate: true);
      case CoachType.spark:
        final approved = await SparkExitCheckSheet.show(
          context,
          sessionTitle: resolvedTitle,
          remainingLabel: _fmt(_remaining),
        );
        if (approved && mounted) {
          await _finish(bypassCoachGate: true);
        }
      case CoachType.grind:
        _showGrindLockedNotice();
    }
  }

  Future<void> _startOrResume(String resolvedTitle) async {
    if (_busy) return;

    if (_state == FocusState.idle) {
      final proceed = await _ensureShieldPermissionsOrProceed();
      if (!proceed || !mounted) return;
    }

    final api = context.read<ApiService>();
    setState(() => _busy = true);

    try {
      if (_state == FocusState.paused && _sessionId != null) {
        final resumed = await api.resumeFocusSession(_sessionId!);
        if (!mounted) return;
        _applyServerSession(resumed);
        await _syncShield(resumed.title, active: true);
      } else {
        final created = await api.startFocusSession(
          title: resolvedTitle,
          plannedMinutes: _selectedMinutes,
          goalId: widget.goalId,
          taskId: widget.taskId,
        );
        if (!mounted) return;
        _switchCount = 0;
        _applyServerSession(created);
        await _syncShield(created.title, active: true);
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
    final coach = _currentCoach(listen: false);
    if (_isGrindLocked(coach)) {
      _showGrindLockedNotice();
      return;
    }
    final api = context.read<ApiService>();
    _timer?.cancel();
    setState(() => _busy = true);

    try {
      final paused = await api.pauseFocusSession(_sessionId!);
      if (!mounted) return;
      _applyServerSession(paused);
      await _syncShield(paused.title, active: false);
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

  Future<void> _finish({bool bypassCoachGate = false}) async {
    if (_busy) return;
    if (!bypassCoachGate && _isGrindLocked(_currentCoach(listen: false))) {
      _showGrindLockedNotice();
      return;
    }
    _timer?.cancel();
    await FocusBlockerService.stopBlocking();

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
      _total = _selectedMinutes * 60;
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
            (insights.deepWorkPct +
                    insights.taskSwitchingPct +
                    insights.idleTimePct) >
                0
        ? '${insights.deepWorkPct}%'
        : '—';

    final p = context.hd;
    final isIdle = _state == FocusState.idle;
    final isCustom = !_presetMinutes.contains(_selectedMinutes);
    final coach = _currentCoach(listen: true);
    final grindLocked = _isGrindLocked(coach);

    return PopScope(
      canPop: !grindLocked,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && grindLocked) {
          _showGrindLockedNotice();
        }
      },
      child: Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(
                streak: insights?.streakDays ?? 0,
                locked: grindLocked,
                onLockedBackTap: _showGrindLockedNotice,
              ),
              const SizedBox(height: 14),
              _CoachFocusRuleBanner(coach: coach),
              const SizedBox(height: 16),
              Center(child: _StateChip(state: _state)),
              const SizedBox(height: 14),
              Text(title,
                  textAlign: TextAlign.center,
                  style: _t(24, FontWeight.w800, p.ink)),
              const SizedBox(height: 6),
              Text(
                '"The secret of getting ahead is getting\nstarted."',
                textAlign: TextAlign.center,
                style: _t(13, FontWeight.w400, p.faint, h: 1.4)
                    .copyWith(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 20),
              Center(
                child: SizedBox(
                  width: 240,
                  height: 240,
                  child: CustomPaint(
                    painter: _RingPainter(progress, p.track, p.amber),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_fmt(_remaining),
                              style: _t(50, FontWeight.w800, p.ink)),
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
              if (isIdle) ...[
                const SizedBox(height: 20),
                Text(
                  'FOCUS DURATION',
                  textAlign: TextAlign.center,
                  style: _t(10, FontWeight.w800, p.muted, ls: 1.2),
                ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in _presetMinutes)
                      _DurationChip(
                        label: '${m}m',
                        selected: _selectedMinutes == m,
                        onTap: () => _selectDuration(m),
                      ),
                    _DurationChip(
                      label: isCustom ? '${_selectedMinutes}m' : 'Custom',
                      selected: isCustom,
                      icon: Icons.tune_rounded,
                      onTap: _openCustomDurationSheet,
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 22),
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
              const SizedBox(height: 20),
              _FocusShieldCard(
                blockTikTok: _blockTikTok,
                blockInstagram: _blockInstagram,
                blockYouTube: _blockYouTube,
                enabled: isIdle,
                shieldReady: _permissions.allGranted,
                onToggleTikTok: (v) => setState(() => _blockTikTok = v),
                onToggleInstagram: (v) => setState(() => _blockInstagram = v),
                onToggleYouTube: (v) => setState(() => _blockYouTube = v),
                onConfigurePermissions: _ensureShieldPermissionsOrProceed,
              ),
              const SizedBox(height: 18),
              _PrimaryAction(
                state: _state,
                busy: _busy,
                pauseLocked: grindLocked,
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
                    disabledBackgroundColor: p.amber.withValues(alpha: 0.4),
                    disabledForegroundColor:
                        HonestDonePalette.black.withValues(alpha: 0.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _busy || _state == FocusState.idle || grindLocked
                      ? null
                      : () => _requestFinish(title),
                  icon: Icon(
                    grindLocked ? Icons.lock_rounded : Icons.check_circle,
                    size: 18,
                  ),
                  label: Text(
                    grindLocked ? 'LOCKED UNTIL 00:00' : 'FINISH',
                    style: _t(13, FontWeight.w800, HonestDonePalette.black,
                        ls: 1),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                      child:
                          _Stat(value: focusedLabel, label: "TODAY'S FOCUS")),
                  const SizedBox(width: 12),
                  Expanded(child: _Stat(value: efficiency, label: 'EFFICIENCY')),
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
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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

class _DurationChip extends StatelessWidget {
  const _DurationChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? p.amber : p.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? (p.isDark ? p.amber : HonestDonePalette.black)
                : p.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: selected ? HonestDonePalette.black : p.muted,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: _t(
                13,
                FontWeight.w800,
                selected ? HonestDonePalette.black : p.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return PressScale(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: p.surfaceMuted,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: Icon(icon, color: p.ink),
      ),
    );
  }
}

class _FocusShieldCard extends StatelessWidget {
  const _FocusShieldCard({
    required this.blockTikTok,
    required this.blockInstagram,
    required this.blockYouTube,
    required this.enabled,
    required this.shieldReady,
    required this.onToggleTikTok,
    required this.onToggleInstagram,
    required this.onToggleYouTube,
    required this.onConfigurePermissions,
  });

  final bool blockTikTok;
  final bool blockInstagram;
  final bool blockYouTube;
  final bool enabled;
  final bool shieldReady;
  final ValueChanged<bool> onToggleTikTok;
  final ValueChanged<bool> onToggleInstagram;
  final ValueChanged<bool> onToggleYouTube;
  final VoidCallback onConfigurePermissions;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final anySelected = blockTikTok || blockInstagram || blockYouTube;

    return Container(
      padding: const EdgeInsets.all(14),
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
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: p.amberSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.shield_outlined, size: 17, color: p.amberDeep),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Focus Shield', style: _t(14, FontWeight.w800, p.ink)),
                    Text(
                      anySelected
                          ? 'Blocks selected apps while timer runs'
                          : 'No apps selected to block',
                      style: _t(11, FontWeight.w500, p.muted),
                    ),
                  ],
                ),
              ),
              if (FocusBlockerService.isSupported && !shieldReady && anySelected)
                PressScale(
                  onTap: onConfigurePermissions,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: p.amberSoft,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: p.amberBorder),
                    ),
                    child: Text('Setup',
                        style: _t(11, FontWeight.w800, p.amberDeep)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _AppBlockChip(
                label: 'TikTok',
                selected: blockTikTok,
                enabled: enabled,
                onTap: () => onToggleTikTok(!blockTikTok),
              ),
              _AppBlockChip(
                label: 'Instagram',
                selected: blockInstagram,
                enabled: enabled,
                onTap: () => onToggleInstagram(!blockInstagram),
              ),
              _AppBlockChip(
                label: 'YouTube',
                selected: blockYouTube,
                enabled: enabled,
                onTap: () => onToggleYouTube(!blockYouTube),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AppBlockChip extends StatelessWidget {
  const _AppBlockChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? p.amberSoft : p.surfaceMuted,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? p.amber : p.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? Icons.block_rounded : Icons.add_rounded,
              size: 14,
              color: selected ? p.amberDeep : p.muted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: _t(
                12,
                FontWeight.w700,
                selected ? p.ink : p.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onGrant,
  });

  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onGrant;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Icon(
            granted ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            color: granted ? p.amberDeep : p.muted,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _t(14, FontWeight.w700, p.ink)),
                Text(subtitle, style: _t(11, FontWeight.w500, p.muted)),
              ],
            ),
          ),
          if (!granted)
            PressScale(
              onTap: onGrant,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: p.border),
                ),
                child: Text('Allow', style: _t(12, FontWeight.w800, p.ink)),
              ),
            ),
        ],
      ),
    );
  }
}

class _CoachFocusRuleBanner extends StatelessWidget {
  const _CoachFocusRuleBanner({required this.coach});
  final CoachInfo coach;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final rule = switch (coach.type) {
      CoachType.sunny => 'Friendly mode · You can finish the timer anytime.',
      CoachType.spark =>
        'Balanced mode · Ending early requires 2 honest reflections (200+ chars each).',
      CoachType.grind =>
        'Strict mode · Timer cannot be paused or stopped until it hits 00:00.',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: coach.type == CoachType.grind ? p.amber : p.border,
        ),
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
                  'COACH ${coach.name.toUpperCase()}',
                  style: _t(10, FontWeight.w800, p.amberDeep, ls: 1.0),
                ),
                const SizedBox(height: 1),
                Text(
                  rule,
                  style: _t(12, FontWeight.w500, p.muted, h: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.streak,
    this.locked = false,
    this.onLockedBackTap,
  });
  final int streak;
  final bool locked;
  final VoidCallback? onLockedBackTap;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final canPop = Navigator.of(context).canPop();
    return Row(
      children: [
        if (canPop) ...[
          PressScale(
            onTap: locked
                ? onLockedBackTap
                : () => Navigator.of(context).pop(),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: p.surfaceMuted,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.border),
              ),
              child: Icon(
                locked ? Icons.lock_outline_rounded : Icons.arrow_back_rounded,
                size: 19,
                color: locked ? p.faint : p.ink,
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
    this.pauseLocked = false,
  });

  final FocusState state;
  final bool busy;
  final bool pauseLocked;
  final VoidCallback onStart;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    final s = context.s;
    final running = state == FocusState.running;
    final lockedNow = running && pauseLocked;
    final label = switch (state) {
      FocusState.idle => s.start,
      FocusState.running => lockedNow ? 'LOCKED BY GRIND' : s.pause,
      FocusState.paused => s.resume,
      FocusState.finished => s.restart,
    };
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          backgroundColor: p.card,
          foregroundColor: lockedNow ? p.muted : p.ink,
          side: BorderSide(color: p.border),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: (busy || lockedNow) ? null : (running ? onPause : onStart),
        icon: Icon(
          lockedNow
              ? Icons.lock_outline_rounded
              : (running
                  ? Icons.pause_circle_outline
                  : Icons.play_circle_outline),
          size: 18,
        ),
        label: Text(
          label,
          style: _t(13, FontWeight.w800, lockedNow ? p.muted : p.ink, ls: 1),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.hd;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: p.card,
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
