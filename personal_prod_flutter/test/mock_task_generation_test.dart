import 'package:flutter_test/flutter_test.dart';

import 'package:personal_prod/api/api_client.dart';
import 'package:personal_prod/api/api_service.dart';
import 'package:personal_prod/api/token_store.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/state/tasks_provider.dart';

void main() {
  late TasksProvider tasks;

  setUp(() {
    final tokens = TokenStore();
    final api = ApiService(
      tokens: tokens,
      client: ApiClient(
        baseUrl: 'http://localhost:1',
        readAccessToken: () async => null,
        supplyRefreshToken: () async => false,
      ),
    );
    tasks = TasksProvider(api: api);
  });

  tearDown(() => tasks.dispose());

  test('generates one described local task per goal day with a quiz', () async {
    final today = DateTime.now();
    final targetDate = DateTime(today.year, today.month, today.day + 4);
    final goal = Goal(
      id: 'goal-local-demo',
      name: 'Learn Flutter',
      description: 'Build mobile apps',
      targetDate: targetDate,
      progress: 0,
      taskCount: 0,
      completedTaskCount: 0,
    );

    expect(await tasks.generateForGoal(goal), isTrue);

    final generated = tasks.tasks
        .where((task) => task.goalId == goal.id)
        .toList();
    expect(generated, hasLength(5));
    expect(
      generated
          .map(
            (task) => DateTime(
              task.scheduleTime.year,
              task.scheduleTime.month,
              task.scheduleTime.day,
            ),
          )
          .toSet(),
      hasLength(5),
    );
    for (final task in generated) {
      expect(task.id, startsWith('mock-'));
      expect(task.description, isNotEmpty);
      expect(task.endDate, isNotNull);
      expect(
        task.endDate!.isAfter(
          DateTime(
            targetDate.year,
            targetDate.month,
            targetDate.day,
            23,
            59,
            59,
          ),
        ),
        isFalse,
      );
      expect(await tasks.questionsFor(task.id), hasLength(3));
    }
  });

  test('a 30-day goal receives 30 daily task objectives', () async {
    final today = DateTime.now();
    final goal = Goal(
      id: 'goal-30-days',
      name: 'Build a portfolio',
      description: 'Finish and publish portfolio projects',
      targetDate: DateTime(today.year, today.month, today.day + 29),
      progress: 0,
      taskCount: 0,
      completedTaskCount: 0,
    );

    expect(await tasks.generateForGoal(goal), isTrue);
    final generated = tasks.tasks.where((task) => task.goalId == goal.id);
    expect(generated, hasLength(30));
    expect(generated.every((task) => task.description.isNotEmpty), isTrue);
  });

  test(
    'submitting every local quiz answer completes the mock task offline',
    () async {
      final goal = Goal(
        id: 'goal-local-quiz',
        name: 'Practice Dart',
        description: '',
        targetDate: DateTime.now().add(const Duration(days: 10)),
        progress: 0,
        taskCount: 0,
        completedTaskCount: 0,
      );
      await tasks.generateForGoal(goal);
      final task = tasks.tasks.firstWhere((item) => item.goalId == goal.id);
      final questions = await tasks.questionsFor(task.id);
      final answers = <String, String>{
        for (final question in questions)
          question.id: question.options.first.id,
      };

      expect(
        await tasks.submitQuizAnswers(task.id, questions, answers),
        isTrue,
      );
      expect(
        tasks.tasks.firstWhere((item) => item.id == task.id).isCompleted,
        isTrue,
      );
    },
  );
}
