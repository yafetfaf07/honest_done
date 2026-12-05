import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/models.dart';

/// Owns on-device reminders for tasks.
///
/// Alarms are registered with Android's AlarmManager rather than delivered by
/// the backend's WebSocket, because Android tears down background sockets
/// aggressively and the reminder has to fire whether or not the app is running.
/// [RealtimeService] covers the live-while-open case separately.
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  /// How far ahead of a task's schedule time to warn. Matches the backend's
  /// "starting in 5 minutes" message so both channels agree.
  static const Duration leadTime = Duration(minutes: 5);

  static const AndroidNotificationChannel _remindersChannel =
      AndroidNotificationChannel(
    'task_reminders',
    'Task reminders',
    description: 'Warns you shortly before a task is scheduled to start.',
    importance: Importance.high,
  );

  bool _initialised = false;
  bool _permissionGranted = false;
  bool _exactAlarmsGranted = false;
  bool _permissionsRequested = false;
  Future<void>? _initFuture;
  List<Task> _lastSyncedTasks = const <Task>[];

  bool get permissionGranted => _permissionGranted;

  /// Whether reminders will land at the requested minute.
  ///
  /// Android 14+ does not grant SCHEDULE_EXACT_ALARM on install, and revoking
  /// it cancels every pending alarm, so this is re-read on each launch rather
  /// than cached.
  bool get exactAlarmsGranted => _exactAlarmsGranted;

  /// Prepares the plugin and the timezone database without showing any system
  /// permission dialogs or Settings screens.
  ///
  /// Safe to call more than once. Failures are contained so a plugin problem
  /// degrades the app to having no reminders instead of blocking startup.
  Future<void> init() {
    if (_initialised) return Future.value();
    return _initFuture ??= _runInit();
  }

  Future<void> _runInit() async {
    try {
      tzdata.initializeTimeZones();
      await _applyDeviceTimezone();

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: _handleResponse,
      );

      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      await android?.createNotificationChannel(_remindersChannel);

      _permissionGranted = await _checkNotificationPermission(android);
      _exactAlarmsGranted = await _checkExactAlarmPermission(android);
      _initialised = true;
    } catch (error, stack) {
      debugPrint('NotificationService.init failed: $error\n$stack');
    } finally {
      _initFuture = null;
    }
  }

  /// Requests notification and exact-alarm permissions once the UI is visible
  /// and the user is signed in.
  Future<void> requestPermissions() async {
    await init();
    if (!_initialised || _permissionsRequested) return;
    _permissionsRequested = true;

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;

    _permissionGranted = await _requestNotificationPermission(android);
    _exactAlarmsGranted = await _ensureExactAlarmPermission(android);

    // If tasks loaded before the user granted notification permission, schedule
    // their alarms now that permission is active.
    if (_permissionGranted && _lastSyncedTasks.isNotEmpty) {
      await syncAll(_lastSyncedTasks);
    }
  }

  Future<bool> _checkNotificationPermission(
    AndroidFlutterLocalNotificationsPlugin? android,
  ) async {
    if (android == null) return false;
    try {
      return await android.areNotificationsEnabled() == true;
    } catch (error) {
      debugPrint('Notification permission check failed: $error');
      return false;
    }
  }

  Future<bool> _checkExactAlarmPermission(
    AndroidFlutterLocalNotificationsPlugin? android,
  ) async {
    if (android == null) return false;
    try {
      return await android.canScheduleExactNotifications() == true;
    } catch (error) {
      debugPrint('Exact alarm permission check failed: $error');
      return false;
    }
  }

  Future<bool> _requestNotificationPermission(
    AndroidFlutterLocalNotificationsPlugin? android,
  ) async {
    if (android == null) return false;
    try {
      // The plugin returns null on platforms that cannot answer, which for this
      // app means a non-Android build.
      if (await android.areNotificationsEnabled() != true) {
        await android.requestNotificationsPermission();
      }
      return await android.areNotificationsEnabled() == true;
    } catch (error) {
      debugPrint('Notification permission check failed: $error');
      return false;
    }
  }

  /// Points the timezone database at the device's own zone.
  ///
  /// `tz.local` defaults to UTC unless it is set explicitly, which would place
  /// every alarm in the wrong offset. Reading the device's IANA name (rather
  /// than reusing the host's offset) is also what keeps a scheduled alarm
  /// correct across a daylight-saving transition.
  Future<void> _applyDeviceTimezone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (error) {
      debugPrint('Falling back to UTC timezone: $error');
      tz.setLocalLocation(tz.UTC);
    }
  }

  /// Asks for exact-alarm access once.
  ///
  /// SCHEDULE_EXACT_ALARM is denied by default from Android 14, and
  /// requestExactAlarmsPermission() opens the system settings screen, so it is
  /// only asked for when the user has not already been through it.
  Future<bool> _ensureExactAlarmPermission(
    AndroidFlutterLocalNotificationsPlugin? android,
  ) async {
    if (android == null) return false;
    try {
      if (await android.canScheduleExactNotifications() == true) {
        return true;
      }
      await android.requestExactAlarmsPermission();
      return await android.canScheduleExactNotifications() == true;
    } catch (error) {
      debugPrint('Exact alarm permission check failed: $error');
      return false;
    }
  }

  /// Registers the reminder for [task].
  ///
  /// Uses a stable id derived from the task's uuid, so re-scheduling the same
  /// task replaces its pending alarm instead of adding a second one. That makes
  /// the resync in [syncAll] idempotent, and safe to run on every launch.
  Future<void> scheduleFor(Task task) async {
    if (!_initialised && _initFuture != null) await _initFuture;
    if (!_initialised || !_permissionGranted) return;
    if (task.isCompleted) return;

    final now = DateTime.now();
    final scheduled = task.scheduleTime.toLocal();
    if (!scheduled.isAfter(now)) return;
    final early = scheduled.subtract(leadTime);
    final fireAt = early.isAfter(now) ? early : scheduled;
    final title = early.isAfter(now) ? 'Task starting in 5 min' : 'Time for your task';

    try {
      await _plugin.zonedSchedule(
        id: notificationIdFor(task.id),
        title: title,
        body: task.title,
        scheduledDate: tz.TZDateTime.from(fireAt, tz.local),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'task_reminders',
            'Task reminders',
            channelDescription:
                'Warns you shortly before a task is scheduled to start.',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: _exactAlarmsGranted
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: task.id,
      );
    } catch (error, stack) {
      debugPrint('Failed to schedule reminder for ${task.id}: $error\n$stack');
    }
  }

  /// Drops the reminder for a task that was completed or deleted.
  Future<void> cancelFor(String taskId) async {
    if (!_initialised) return;
    try {
      await _plugin.cancel(id: notificationIdFor(taskId));
    } catch (error) {
      debugPrint('Failed to cancel reminder for $taskId: $error');
    }
  }

  /// Re-registers every pending future task.
  ///
  /// This is what repairs alarms lost to a reboot, an app upgrade, or the user
  /// revoking exact-alarm access, since Android discards pending alarms when
  /// the permission is withdrawn. Stale alarms for tasks that no longer exist
  /// or have already passed are cancelled first so they cannot fire late.
  Future<void> syncAll(List<Task> tasks) async {
    _lastSyncedTasks = List<Task>.unmodifiable(tasks);
    if (!_initialised && _initFuture != null) await _initFuture;
    if (!_initialised) return;

    final now = DateTime.now();
    final live = <int, Task>{};
    for (final task in tasks) {
      if (task.isCompleted) continue;
      if (!task.scheduleTime.toLocal().isAfter(now)) continue;
      live[notificationIdFor(task.id)] = task;
    }

    try {
      for (final pending in await _plugin.pendingNotificationRequests()) {
        if (!live.containsKey(pending.id)) {
          await _plugin.cancel(id: pending.id);
        }
      }

      for (final task in live.values) {
        await scheduleFor(task);
      }
    } catch (error, stack) {
      debugPrint('Reminder sync failed: $error\n$stack');
    }
  }

  /// Clears every pending alarm, used on sign-out so one account never inherits
  /// another's reminders.
  Future<void> cancelAll() async {
    if (!_initialised) return;
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (error) {
      debugPrint('Failed to cancel all reminders: $error');
    }
  }

  void _handleResponse(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
  }
}

/// Maps a task uuid to the 32-bit int Android uses to identify an alarm.
///
/// Dart's `String.hashCode` is not guaranteed stable across runs or isolates,
/// and an id that shifted between launches would leave the previous alarm
/// orphaned and the new one stacking on top. FNV-1a is fixed and cheap, and
/// avoids 0, which Android treats as "no id".
int notificationIdFor(String taskId) {
  const int offsetBasis = 0x811c9dc5;
  const int prime = 0x01000193;
  const int mask = 0xffffffff;

  var hash = offsetBasis;
  for (final unit in taskId.codeUnits) {
    hash = (hash ^ unit) & mask;
    hash = (hash * prime) & mask;
  }
  return hash == 0 ? 1 : hash;
}
