import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/realtime_service.dart';

/// Holds reminders that arrived over the socket while the app was open.
///
/// The socket is only a convenience for the foreground case; the reminder that
/// has to fire when the app is dead is an on-device alarm scheduled by
/// NotificationService. Nothing here posts a system notification, so a task
/// never produces two popups.
class RemindersProvider extends ChangeNotifier {
  RemindersProvider({required this.realtime}) {
    _subscription = realtime.reminders.listen(_onReminder);
  }

  final RealtimeService realtime;
  late final StreamSubscription<RealtimeTaskReminder> _subscription;

  /// Newest first, bounded so a long session cannot grow without limit.
  final List<RealtimeTaskReminder> _recent = <RealtimeTaskReminder>[];

  /// The most recent reminder, used to raise a single banner.
  RealtimeTaskReminder? _current;

  static const int _maxRecent = 20;

  RealtimeTaskReminder? get current => _current;
  List<RealtimeTaskReminder> get recent => List.unmodifiable(_recent);

  /// Drops the banner once it has been shown.
  void acknowledge() {
    if (_current == null) return;
    _current = null;
    notifyListeners();
  }

  void _onReminder(RealtimeTaskReminder reminder) {
    _recent.insert(0, reminder);
    if (_recent.length > _maxRecent) {
      _recent.removeRange(_maxRecent, _recent.length);
    }
    _current = reminder;
    notifyListeners();
  }

  /// Opens the socket. Called when a session starts.
  Future<void> connect() => realtime.connect();

  /// Closes the socket and clears banners. Called on sign-out so the next user
  /// does not see the previous one's reminders.
  Future<void> disconnect() async {
    await realtime.disconnect();
    _recent.clear();
    _current = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription.cancel();
    realtime.dispose();
    super.dispose();
  }
}
