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
  final Map<String, Task> _mockTasks = <String, Task>{};
  final Map<String, List<Question>> _mockQuestions = <String, List<Question>>{};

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
      _tasks = <Task>[...await api.tasks(), ..._mockTasks.values];
      _state = LoadState.ready;
      // Android discards pending alarms on reboot and whenever exact-alarm
      // access is revoked, so every load re-registers from the server's list
      // rather than trusting whatever survived on the device.
      unawaited(_notifications?.syncAll(_tasks) ?? Future<void>.value());
    } on ApiException catch (e) {
      // A brand new account gets 404 from getTask; that is an empty list, not a
      // failure, and must not be shown as an error.
      if (e.statusCode == 404) {
        _tasks = _mockTasks.values.toList(growable: false);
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
      if (_mockTasks.containsKey(task.id)) {
        final updated = _withCompletion(task, completed);
        _replace(updated);
        _error = null;
        if (completed) {
          unawaited(_notifications?.cancelFor(task.id) ?? Future<void>.value());
        } else {
          unawaited(
            _notifications?.scheduleFor(updated) ?? Future<void>.value(),
          );
        }
        return true;
      }

      final updated = await api.setTaskCompleted(task.id, completed);
      _replace(updated);
      // A completed task should not keep warning about its old schedule, and an
      // un-completed one needs its alarm back.
      if (completed) {
        unawaited(_notifications?.cancelFor(task.id) ?? Future<void>.value());
      } else {
        unawaited(_notifications?.scheduleFor(updated) ?? Future<void>.value());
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

  Future<bool> generateForGoal(Goal goal) async {
    final goalId = goal.id;
    final now = DateTime.now();
    final startDay = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(
      goal.targetDate.year,
      goal.targetDate.month,
      goal.targetDate.day,
    );
    final dayCount = targetDay.difference(startDay).inDays + 1;
    if (dayCount <= 0) {
      _error =
          'The goal target date has passed; no mock tasks can be scheduled.';
      notifyListeners();
      return false;
    }

    const dailyPlan = <({String title, String objective})>[
      (
        title: 'Define today’s milestone',
        objective: 'Choose one concrete result that moves the goal forward.',
      ),
      (
        title: 'Learn one core concept',
        objective:
            'Study one important idea and write a short explanation in your own words.',
      ),
      (
        title: 'Practice with an example',
        objective: 'Apply what you learned to a small, realistic example.',
      ),
      (
        title: 'Recall without looking',
        objective:
            'List the key steps from memory, then check what you missed.',
      ),
      (
        title: 'Build on yesterday',
        objective:
            'Use yesterday’s result as the starting point for the next small step.',
      ),
      (
        title: 'Review and improve',
        objective:
            'Review recent work, fix one gap, and note what is clearer now.',
      ),
      (
        title: 'Weekly progress check',
        objective:
            'Summarize your progress and choose the next priority for the goal.',
      ),
    ];
    final batchId = DateTime.now().microsecondsSinceEpoch;
    final generated = <Task>[];

    for (var dayOffset = 0; dayOffset < dayCount; dayOffset++) {
      final taskDay = startDay.add(Duration(days: dayOffset));
      final scheduleTime = _scheduleTimeForTaskDay(taskDay, now);
      final dayEnd = DateTime(
        taskDay.year,
        taskDay.month,
        taskDay.day,
        23,
        59,
        59,
      );
      final targetEnd = DateTime(
        targetDay.year,
        targetDay.month,
        targetDay.day,
        23,
        59,
        59,
      );
      final plan = dailyPlan[dayOffset % dailyPlan.length];
      final week = dayOffset ~/ dailyPlan.length + 1;
      final taskId = 'mock-$batchId-$dayOffset';
      final task = Task(
        id: taskId,
        title: '${goal.name} · Day ${dayOffset + 1}: ${plan.title}',
        description: '${plan.objective} Week $week of your plan.',
        scheduleTime: scheduleTime,
        endDate: dayEnd.isAfter(targetEnd) ? targetEnd : dayEnd,
        completeTime: null,
        status: Task.statusPending,
        goalId: goalId,
      );
      generated.add(task);
      _mockTasks[taskId] = task;
      _mockQuestions[taskId] = _mockQuizFor(task, goal.name);
    }

    _tasks = <Task>[..._tasks, ...generated];
    _error = null;
    unawaited(_notifications?.syncAll(_tasks) ?? Future<void>.value());
    notifyListeners();
    return true;
  }

  DateTime _scheduleTimeForTaskDay(DateTime day, DateTime now) {
    final isToday =
        day.year == now.year && day.month == now.month && day.day == now.day;
    if (!isToday) return DateTime(day.year, day.month, day.day, 9);

    final soon = now.add(const Duration(minutes: 30));
    if (soon.year != day.year ||
        soon.month != day.month ||
        soon.day != day.day) {
      return DateTime(day.year, day.month, day.day, 23, 59);
    }
    final roundedMinute = ((soon.minute + 29) ~/ 30) * 30;
    final scheduled = DateTime(
      day.year,
      day.month,
      day.day,
      soon.hour + roundedMinute ~/ 60,
      roundedMinute % 60,
    );
    final dayEnd = DateTime(day.year, day.month, day.day, 23, 59);
    return scheduled.isAfter(dayEnd) ? dayEnd : scheduled;
  }

  /// Stores a mock quiz locally or posts answers for a backend-backed task.
  Future<bool> submitQuizAnswers(
    String taskId,
    List<Question> questions,
    Map<String, String> answers,
  ) async {
    if (questions.isEmpty || questions.any((q) => !answers.containsKey(q.id))) {
      _error = 'Answer every question before submitting.';
      notifyListeners();
      return false;
    }

    if (_mockTasks.containsKey(taskId)) {
      final questionsById = <String, Question>{
        for (final question in _mockQuestions[taskId] ?? const <Question>[])
          question.id: question,
      };
      final answersMatchQuiz =
          questions.length == questionsById.length &&
          questions.every(
            (question) =>
                questionsById.containsKey(question.id) &&
                question.options.any(
                  (option) => option.id == answers[question.id],
                ),
          );
      if (!answersMatchQuiz ||
          questions.any((question) => !answers.containsKey(question.id))) {
        _error = 'Answer every mock question with one of its options.';
        notifyListeners();
        return false;
      }

      final task = _mockTasks[taskId]!;
      final completed = _withCompletion(task, true);
      _mockTasks[taskId] = completed;
      _replace(completed);
      _error = null;
      unawaited(_notifications?.cancelFor(taskId) ?? Future<void>.value());
      notifyListeners();
      return true;
    }

    try {
      var completed = false;
      for (final question in questions) {
        completed = await api.answerQuestion(
          taskId: taskId,
          questionId: question.id,
          optionId: answers[question.id]!,
        );
      }
      if (!completed) {
        _error = 'Answers were saved, but the task is not yet complete.';
        notifyListeners();
        return false;
      }

      _tasks = <Task>[...await api.tasks(), ..._mockTasks.values];
      _error = null;
      unawaited(_notifications?.syncAll(_tasks) ?? Future<void>.value());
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
    if (_mockTasks.remove(taskId) != null) {
      _mockQuestions.remove(taskId);
      unawaited(_notifications?.cancelFor(taskId) ?? Future<void>.value());
      notifyListeners();
      return true;
    }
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
    final mockQuestions = _mockQuestions[taskId];
    if (mockQuestions != null) return Future.value(mockQuestions);
    return api.questionsForTask(taskId);
  }

  List<Question> _mockQuizFor(Task task, String goalName) {
    final definitions = <({String prompt, List<String> options, int correct})>[
      (
        prompt: 'What is the best first step toward "$goalName"?',
        options: [
          'Break the goal into one small, actionable step',
          'Wait until a completely free day appears',
          'Try to do everything at once',
        ],
        correct: 0,
      ),
      (
        prompt: 'How can you check what you learned in "${task.title}"?',
        options: [
          'Recall the key idea in your own words',
          'Reread without trying to remember anything',
          'Skip reviewing what you practiced',
        ],
        correct: 0,
      ),
      (
        prompt: 'If this task feels difficult, what is a useful next move?',
        options: [
          'Make the step smaller and try a concrete example',
          'Abandon the goal immediately',
          'Repeat the same approach without checking it',
        ],
        correct: 0,
      ),
    ];

    return [
      for (
        var questionIndex = 0;
        questionIndex < definitions.length;
        questionIndex++
      )
        Question(
          id: '${task.id}-question-$questionIndex',
          text: definitions[questionIndex].prompt,
          todoId: task.id,
          options: [
            for (
              var optionIndex = 0;
              optionIndex < definitions[questionIndex].options.length;
              optionIndex++
            )
              QuestionOption(
                id: '${task.id}-question-$questionIndex-option-$optionIndex',
                text: definitions[questionIndex].options[optionIndex],
                isCorrect: optionIndex == definitions[questionIndex].correct,
              ),
          ],
        ),
    ];
  }

  Task _withCompletion(Task task, bool completed) => Task(
    id: task.id,
    title: task.title,
    description: task.description,
    scheduleTime: task.scheduleTime,
    endDate: task.endDate,
    completeTime: completed ? DateTime.now() : null,
    status: completed ? Task.statusCompleted : Task.statusPending,
    goalId: task.goalId,
  );

  void _replace(Task updated) {
    _tasks = _tasks
        .map((t) => t.id == updated.id ? updated : t)
        .toList(growable: false);
  }
}
