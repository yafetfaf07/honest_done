/// A goal, with progress derived server-side from its completed tasks.
class Goal {
  const Goal({
    required this.id,
    required this.name,
    required this.description,
    required this.targetDate,
    required this.progress,
    required this.taskCount,
    required this.completedTaskCount,
    this.coachType = 'spark',
    this.preferredTaskTime = '18:00',
  });

  final String id;
  final String name;
  final String description;
  final DateTime targetDate;

  /// 0-100.
  final int progress;
  final int taskCount;
  final int completedTaskCount;
  final String coachType;
  final String preferredTaskTime;

  factory Goal.fromJson(Map<String, dynamic> json) {
    return Goal(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      targetDate: _parseDate(json['target_date']),
      progress: _asInt(json['progress']),
      taskCount: _asInt(json['task_count']),
      completedTaskCount: _asInt(json['completed_task_count']),
      coachType: (json['coach_type'] as String?)?.isNotEmpty == true
          ? json['coach_type'] as String
          : 'spark',
      preferredTaskTime:
          (json['preferred_task_time'] as String?)?.isNotEmpty == true
              ? json['preferred_task_time'] as String
              : '18:00',
    );
  }
}

/// A task belonging to a goal.
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.scheduleTime,
    required this.completeTime,
    required this.status,
    required this.goalId,
    this.description = '',
    this.endDate,
    this.quizTotal = 0,
    this.quizAnswered = 0,
    this.quizCorrect = 0,
    this.quizScorePct = 0,
  });

  static const String statusPending = 'pending';
  static const String statusCompleted = 'completed';

  final String id;
  final String title;
  final String description;
  final DateTime scheduleTime;
  final DateTime? endDate;

  /// Go's zero time when the task is not done, which serialises as
  /// `0001-01-01T00:00:00Z`. Treated as "no completion time".
  final DateTime? completeTime;
  final String status;
  final String goalId;
  final int quizTotal;
  final int quizAnswered;
  final int quizCorrect;
  final int quizScorePct;

  bool get isCompleted => status == statusCompleted;
  bool get hasQuizAttempt => quizTotal > 0 && quizAnswered > 0;
  bool get quizPassed =>
      hasQuizAttempt && quizAnswered >= quizTotal && quizCorrect * 2 >= quizTotal;
  bool get quizNeedsMoreWork =>
      hasQuizAttempt && quizAnswered >= quizTotal && !quizPassed;

  factory Task.fromJson(Map<String, dynamic> json) {
    final rawComplete = _parseDate(json['complete_time']);
    return Task(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      scheduleTime: _parseDate(json['schedule_time']),
      completeTime: _isGoZeroTime(rawComplete) ? null : rawComplete,
      status: json['status'] as String? ?? statusPending,
      goalId: json['goal_id'] as String? ?? '',
      endDate: json['end_date'] == null ? null : _parseDate(json['end_date']),
      quizTotal: _asInt(json['quiz_total']),
      quizAnswered: _asInt(json['quiz_answered']),
      quizCorrect: _asInt(json['quiz_correct']),
      quizScorePct: _asInt(json['quiz_score_pct']),
    );
  }
}

class QuestionOption {
  const QuestionOption({
    required this.id,
    required this.text,
    required this.isCorrect,
  });

  final String id;
  final String text;
  final bool isCorrect;

  factory QuestionOption.fromJson(Map<String, dynamic> json) {
    return QuestionOption(
      id: json['id'] as String? ?? '',
      text: json['text'] as String? ?? '',
      isCorrect: json['is_correct'] as bool? ?? false,
    );
  }
}

class Question {
  const Question({
    required this.id,
    required this.text,
    required this.todoId,
    required this.options,
  });

  final String id;
  final String text;
  final String todoId;
  final List<QuestionOption> options;

  factory Question.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'];
    return Question(
      id: json['id'] as String? ?? '',
      text: json['text'] as String? ?? '',
      todoId: json['todo_id'] as String? ?? '',
      options: rawOptions is List
          ? rawOptions
                .whereType<Map<String, dynamic>>()
                .map(QuestionOption.fromJson)
                .toList(growable: false)
          : const <QuestionOption>[],
    );
  }
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.coachType = 'spark',
    this.avatarUrl = '',
  });

  final String id;
  final String name;
  final String email;
  final String coachType;
  final String avatarUrl;

  UserProfile copyWith({String? coachType, String? avatarUrl}) => UserProfile(
        id: id,
        name: name,
        email: email,
        coachType: coachType ?? this.coachType,
        avatarUrl: avatarUrl ?? this.avatarUrl,
      );

  /// Human-friendly display name. If [name] is empty or happens to hold an
  /// email address, derives a clean name from the local part before `@`.
  String get displayName {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty && !trimmed.contains('@')) return trimmed;
    final source = trimmed.isNotEmpty ? trimmed : email.trim();
    if (source.isEmpty) return '';
    final local = source.split('@').first;
    final cleaned = local.replaceAll(RegExp(r'[._-]+'), ' ').trim();
    if (cleaned.isEmpty) return local;
    return cleaned
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      coachType: (json['coach_type'] as String?)?.isNotEmpty == true
          ? json['coach_type'] as String
          : 'spark',
      avatarUrl: json['avatar_url'] as String? ?? '',
    );
  }
}

class QuizSubmitResult {
  const QuizSubmitResult({
    required this.saved,
    required this.passed,
    required this.needsMoreWork,
    required this.scorePct,
    required this.correctCount,
    required this.totalCount,
    this.errorMessage,
  });

  final bool saved;
  final bool passed;
  final bool needsMoreWork;
  final int scorePct;
  final int correctCount;
  final int totalCount;
  final String? errorMessage;
}

class FocusSession {
  const FocusSession({
    required this.id,
    required this.userId,
    required this.title,
    required this.status,
    required this.plannedMinutes,
    required this.startedAt,
    required this.focusedSeconds,
    required this.pausedSeconds,
    required this.pauseCount,
    required this.switchCount,
    this.goalId,
    this.taskId,
    this.endedAt,
    this.pausedAt,
  });

  final String id;
  final String userId;
  final String? goalId;
  final String? taskId;
  final String title;
  final String status;
  final int plannedMinutes;
  final DateTime startedAt;
  final DateTime? endedAt;
  final DateTime? pausedAt;
  final int focusedSeconds;
  final int pausedSeconds;
  final int pauseCount;
  final int switchCount;

  bool get isRunning => status == 'running';
  bool get isPaused => status == 'paused';

  factory FocusSession.fromJson(Map<String, dynamic> json) {
    return FocusSession(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      goalId: json['goal_id'] as String?,
      taskId: json['task_id'] as String?,
      title: json['title'] as String? ?? 'Focus Session',
      status: json['status'] as String? ?? 'running',
      plannedMinutes: _asInt(json['planned_minutes']),
      startedAt: _parseDate(json['started_at']),
      endedAt: _parseOptionalDate(json['ended_at']),
      pausedAt: _parseOptionalDate(json['paused_at']),
      focusedSeconds: _asInt(json['focused_seconds']),
      pausedSeconds: _asInt(json['paused_seconds']),
      pauseCount: _asInt(json['pause_count']),
      switchCount: _asInt(json['switch_count']),
    );
  }
}

class DailyFocusPoint {
  const DailyFocusPoint({
    required this.date,
    required this.dayLabel,
    required this.focusedSeconds,
  });

  final String date;
  final String dayLabel;
  final int focusedSeconds;

  factory DailyFocusPoint.fromJson(Map<String, dynamic> json) {
    return DailyFocusPoint(
      date: json['date'] as String? ?? '',
      dayLabel: json['day_label'] as String? ?? '',
      focusedSeconds: _asInt(json['focused_seconds']),
    );
  }
}

class WeeklyInsights {
  const WeeklyInsights({
    required this.weekStart,
    required this.weekEnd,
    required this.streakDays,
    required this.totalFocusSeconds,
    required this.previousWeekFocusSeconds,
    required this.weekOverWeekPct,
    required this.hasPreviousWeek,
    required this.dailyFocus,
    required this.goalsCompletedPct,
    required this.activeGoalsCount,
    required this.remainingGoalsCount,
    required this.deepWorkPct,
    required this.taskSwitchingPct,
    required this.idleTimePct,
    this.bestWindowStartHour,
    this.bestWindowEndHour,
    this.quizAccuracyPct = 0,
    this.quizAnsweredCount = 0,
    this.needsReviewTasksCount = 0,
    this.quizAdvice = '',
  });

  final DateTime weekStart;
  final DateTime weekEnd;
  final int streakDays;
  final int totalFocusSeconds;
  final int previousWeekFocusSeconds;
  final int weekOverWeekPct;
  final bool hasPreviousWeek;
  final List<DailyFocusPoint> dailyFocus;
  final int goalsCompletedPct;
  final int activeGoalsCount;
  final int remainingGoalsCount;
  final int? bestWindowStartHour;
  final int? bestWindowEndHour;
  final int deepWorkPct;
  final int taskSwitchingPct;
  final int idleTimePct;
  final int quizAccuracyPct;
  final int quizAnsweredCount;
  final int needsReviewTasksCount;
  final String quizAdvice;

  factory WeeklyInsights.fromJson(Map<String, dynamic> json) {
    final rawDaily = json['daily_focus'];
    return WeeklyInsights(
      weekStart: _parseDate(json['week_start']),
      weekEnd: _parseDate(json['week_end']),
      streakDays: _asInt(json['streak_days']),
      totalFocusSeconds: _asInt(json['total_focus_seconds']),
      previousWeekFocusSeconds: _asInt(json['previous_week_focus_seconds']),
      weekOverWeekPct: _asInt(json['week_over_week_pct']),
      hasPreviousWeek: json['has_previous_week'] as bool? ?? false,
      dailyFocus: rawDaily is List
          ? rawDaily
              .whereType<Map<String, dynamic>>()
              .map(DailyFocusPoint.fromJson)
              .toList(growable: false)
          : const <DailyFocusPoint>[],
      goalsCompletedPct: _asInt(json['goals_completed_pct']),
      activeGoalsCount: _asInt(json['active_goals_count']),
      remainingGoalsCount: _asInt(json['remaining_goals_count']),
      bestWindowStartHour: json['best_window_start_hour'] == null
          ? null
          : _asInt(json['best_window_start_hour']),
      bestWindowEndHour: json['best_window_end_hour'] == null
          ? null
          : _asInt(json['best_window_end_hour']),
      deepWorkPct: _asInt(json['deep_work_pct']),
      taskSwitchingPct: _asInt(json['task_switching_pct']),
      idleTimePct: _asInt(json['idle_time_pct']),
      quizAccuracyPct: _asInt(json['quiz_accuracy_pct']),
      quizAnsweredCount: _asInt(json['quiz_answered_count']),
      needsReviewTasksCount: _asInt(json['needs_review_tasks_count']),
      quizAdvice: json['quiz_advice'] as String? ?? '',
    );
  }
}

DateTime? _parseOptionalDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  final parsed = DateTime.tryParse(value)?.toLocal();
  if (parsed == null || _isGoZeroTime(parsed)) return null;
  return parsed;
}

DateTime _parseDate(Object? value) {
  if (value is! String || value.isEmpty) return DateTime.now();
  return DateTime.tryParse(value)?.toLocal() ?? DateTime.now();
}

/// Go serialises an unset `time.Time` as year 1 rather than null.
bool _isGoZeroTime(DateTime value) {
  return value.year <= 1;
}

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
