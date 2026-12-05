import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/api/api_exception.dart';
import 'package:personal_prod/l10n/app_strings.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/pages/quiz_page.dart';
import 'package:personal_prod/state/goals_provider.dart';
import 'package:personal_prod/state/insights_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';

/// Returns true when [task] is scheduled for a calendar day after today.
bool isFutureTask(Task task) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final scheduled = task.scheduleTime.toLocal();
  final scheduledDay = DateTime(scheduled.year, scheduled.month, scheduled.day);
  return scheduledDay.isAfter(today);
}

/// Completes or reopens a task and keeps derived goal progress in sync.
///
/// Shared by the dashboard and the tasks page so both refresh goals the same way
/// and both offer the task's quiz.
Future<void> toggleTask(BuildContext context, Task task, bool completed) async {
  if (isFutureTask(task)) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.sRead.futureTaskBlocked),
      ),
    );
    return;
  }

  final tasks = context.read<TasksProvider>();
  if (!completed) {
    final ok = await tasks.setCompleted(task, false);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tasks.error ?? 'Could not update that task.')),
      );
      return;
    }
    await context.read<GoalsProvider>().refresh();
    return;
  }

  final questions = await _questionsFor(context, task.id);
  if (!context.mounted) return;
  if (questions == null) return;

  // Existing manually-created tasks may predate quizzes. Keep those completable;
  // generated tasks always have questions and must pass through the quiz.
  if (questions.isEmpty) {
    final ok = await tasks.setCompleted(task, true);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tasks.error ?? 'Could not update that task.')),
      );
      return;
    }
    await context.read<GoalsProvider>().refresh();
    return;
  }

  final completedByQuiz = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => QuizPage(
        taskId: task.id,
        taskTitle: task.title,
        questions: questions,
        onSubmit: tasks.submitQuizAnswers,
      ),
    ),
  );
  if (context.mounted) {
    await context.read<InsightsProvider>().refresh();
    if (completedByQuiz == true && context.mounted) {
      await context.read<GoalsProvider>().refresh();
    }
  }
}

/// Returns the task's questions, or null if the lookup failed.
///
/// A missing quiz is not an error worth interrupting the user for, so network
/// problems are swallowed here rather than surfaced as a failure on completion.
Future<List<Question>?> _questionsFor(
  BuildContext context,
  String taskId,
) async {
  try {
    return await context.read<TasksProvider>().questionsFor(taskId);
  } on ApiException catch (error) {
    if (error.statusCode == 404) return const <Question>[];
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
    return null;
  }
}

/// Deletes a task and refreshes the goal it belonged to.
Future<void> deleteTask(BuildContext context, Task task) async {
  final tasks = context.read<TasksProvider>();
  final ok = await tasks.delete(task.id);
  if (!context.mounted) return;

  if (!ok) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tasks.error ?? 'Could not delete that task.')),
    );
    return;
  }
  await context.read<GoalsProvider>().refresh();
}
