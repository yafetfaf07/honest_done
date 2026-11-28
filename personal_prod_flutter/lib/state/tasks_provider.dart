import 'dart:async';

import 'package:flutter/foundation.dart';

import '../api/api_exception.dart';
import '../api/api_service.dart';
import '../models/models.dart';
import '../services/notification_service.dart';
import 'load_state.dart';

/// Holds the task list and the pending-state of individual rows.
class TasksProvider extends ChangeNotifier {
  // The field stays private, so the lint's `this._notifications` suggestion is
  // not usable: a named parameter cannot be private.
  TasksProvider({required this.api, NotificationService? notifications})
      // ignore: prefer_initializing_formals
      : _notifications = notifications;

  final ApiService api;

  /// Optional so widget tests can build a provider without touching platform
  /// channels for notifications.
  final NotificationService? _notifications;

  LoadState _state = LoadState.idle;
  List<Task> _tasks = const <Task>[];
  String? _error;

  /// Task ids with an in-flight completion request, so a row can show progress
  /// without blocking the rest of the list.
  final Set<String> _pending = <String>{};

  LoadState get state => _state;
  List<Task> get tasks => _tasks;
  String? get error => _error;
  bool get isInitialLoad => _state == LoadState.loading && _tasks.isEmpty;

  bool isPending(String taskId) => _pending.contains(taskId);

  List<Task> get upcoming {
    final open = _tasks.where((t) => !t.isCompleted).toList()
      ..sort((a, b) => a.scheduleTime.compareTo(b.scheduleTime));
    return open;
  }

  List<Task> get completed {
    final done = _tasks.where((t) => t.isCompleted).toList()
      ..sort((a, b) => b.scheduleTime.compareTo(a.scheduleTime));
    return done;
  }

  Future<void> load({bool force = false}) async {
    if (_state == LoadState.loading && !force) return;
    _state = LoadState.loading;
    _error = null;
    notifyListeners();

    try {
      _tasks = await api.tasks();
      _state = LoadState.ready;
      // Android discards pending alarms on reboot and whenever exact-alarm
      // access is revoked, so every load re-registers from the server's list
      // rather than trusting whatever survived on the device.
      unawaited(_notifications?.syncAll(_tasks) ?? Future<void>.value());
    } on ApiException catch (e) {
      // A brand new account gets 404 from getTask; that is an empty list, not a
      // failure, and must not be shown as an error.
      if (e.statusCode == 404) {
        _tasks = const <Task>[];
        _state = LoadState.ready;
        unawaited(_notifications?.cancelAll() ?? Future<void>.value());
      } else {
        _error = e.message;
        _state = LoadState.failed;
      }
    }
    notifyListeners();
  }

  Future<bool> setCompleted(Task task, bool completed) async {
    _pending.add(task.id);
    notifyListeners();

    try {
      final updated = await api.setTaskCompleted(task.id, completed);
      _replace(updated);
      // A completed task should not keep warning about its old schedule, and an
      // un-completed one needs its alarm back.
      if (completed) {
        unawaited(_notifications?.cancelFor(task.id) ?? Future<void>.value());
      } else {
        unawaited(
          _notifications?.scheduleFor(updated) ?? Future<void>.value(),
        );
      }
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _pending.remove(task.id);
      notifyListeners();
    }
  }

  Future<bool> create({
    required String goalId,
    required String title,
    required DateTime scheduleTime,
  }) async {
    try {
      final task = await api.createTask(
        goalId: goalId,
        title: title,
        scheduleTime: scheduleTime,
      );
      _tasks = <Task>[..._tasks, task];
      _error = null;
      unawaited(_notifications?.scheduleFor(task) ?? Future<void>.value());
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> delete(String taskId) async {
    final previous = _tasks;
    _tasks = _tasks.where((t) => t.id != taskId).toList(growable: false);
    notifyListeners();

    try {
      await api.deleteTask(taskId);
      // The row is already gone from the list, so drop its alarm regardless of
      // whether the delete reached the server.
      unawaited(_notifications?.cancelFor(taskId) ?? Future<void>.value());
      return true;
    } on ApiException catch (e) {
      _tasks = previous;
      _error = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<List<Question>> questionsFor(String taskId) {
    return api.questionsForTask(taskId);
  }

  void _replace(Task updated) {
    _tasks = _tasks
        .map((t) => t.id == updated.id ? updated : t)
        .toList(growable: false);
  }
}