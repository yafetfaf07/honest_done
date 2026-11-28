import 'package:flutter/material.dart';
import 'package:personal_prod/theme/colors.dart';
import 'package:personal_prod/theme/spacing.dart';
import 'package:personal_prod/theme/surfaces.dart';

class FocusPage extends StatefulWidget {
  const FocusPage({super.key});

  @override
  State<FocusPage> createState() => _FocusPageState();
}

enum FocusState { idle, running, paused, finished }

class _FocusPageState extends State<FocusPage> with TickerProviderStateMixin {
  FocusState _state = FocusState.idle;
  int _secondsRemaining = 1500; // 25 minutes default
  int _totalSeconds = 1500;
  late AnimationController _ringController;

  @override
  void initState() {
    super.initState();
    _ringController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _ringController.dispose();
    super.dispose();
  }

  void _startSession() {
    setState(() => _state = FocusState.running);
    _simulateTimer();
  }

  void _pauseSession() {
    setState(() => _state = FocusState.paused);
  }

  void _resumeSession() {
    setState(() => _state = FocusState.running);
    _simulateTimer();
  }

  void _finishSession() {
    setState(() => _state = FocusState.finished);
  }

  void _abandonSession() {
    setState(() {
      _state = FocusState.idle;
      _secondsRemaining = _totalSeconds;
    });
  }

  void _simulateTimer() {
    // Placeholder timer - will integrate with backend
    Future.delayed(const Duration(seconds: 1), () {
      if (_state == FocusState.running && _secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
        _simulateTimer();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.layoutMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.space2xl),
              // Countdown ring
              Center(
                child: SizedBox(
                  width: 280,
                  height: 280,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Background ring
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.borderSubtle,
                            width: 2,
                          ),
                        ),
                      ),
                      // Progress ring
                      SizedBox(
                        width: 280,
                        height: 280,
                        child: CustomPaint(
                          painter: _ProgressRingPainter(
                            progress: (_totalSeconds - _secondsRemaining) / _totalSeconds,
                            color: colors.accentSolid,
                          ),
                        ),
                      ),
                      // Center content
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _formatTime(_secondsRemaining),
                            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.accentSolid,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.spaceSm),
                          Text(
                            _getSessionLabel(),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.space2xl),
              // Session metrics
              if (_state != FocusState.idle)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.spaceMd),
                  decoration: AppCard.surfaceCard(context),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Today\'s Total', style: Theme.of(context).textTheme.bodySmall),
                          Text('45m', style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.spaceXl),
              // Action buttons
              if (_state == FocusState.idle)
                ElevatedButton.icon(
                  onPressed: _startSession,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start Focus'),
                ),
              if (_state == FocusState.running)
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _pauseSession,
                        icon: const Icon(Icons.pause),
                        label: const Text('Pause'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.spaceMd),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _abandonSession,
                        icon: const Icon(Icons.close),
                        label: const Text('Abandon'),
                      ),
                    ),
                  ],
                ),
              if (_state == FocusState.paused)
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _resumeSession,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Resume'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.spaceMd),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _finishSession,
                        icon: const Icon(Icons.check),
                        label: const Text('Finish'),
                      ),
                    ),
                  ],
                ),
              if (_state == FocusState.finished)
                Column(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _abandonSession,
                      icon: const Icon(Icons.home),
                      label: const Text('Back to Home'),
                    ),
                  ],
                ),
              const SizedBox(height: AppSpacing.spaceXl),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  String _getSessionLabel() {
    return switch (_state) {
      FocusState.idle => 'Ready to focus?',
      FocusState.running => 'Keep focused',
      FocusState.paused => 'Paused',
      FocusState.finished => 'Great work!',
    };
  }
}

class _ProgressRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  _ProgressRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -3.14159 / 2,
      (2 * 3.14159) * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
