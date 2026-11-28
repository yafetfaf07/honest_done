import 'package:flutter/material.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/api/api_client.dart';
import 'package:personal_prod/api/api_service.dart';
import 'package:personal_prod/api/token_store.dart';
import 'package:personal_prod/components/custom_circular_progress.dart';
import 'package:personal_prod/components/goal_card.dart';
import 'package:personal_prod/components/tasks_list.dart';
import 'package:personal_prod/main.dart';
import 'package:personal_prod/models/models.dart';
import 'package:personal_prod/pages/add_goal_page.dart';
import 'package:personal_prod/pages/goals_page.dart';
import 'package:personal_prod/pages/onboard/onboard_page1.dart';
import 'package:personal_prod/pages/profile_page.dart';
import 'package:personal_prod/pages/tasks_page.dart';
import 'package:personal_prod/services/notification_service.dart';
import 'package:personal_prod/services/realtime_service.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/goals_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';
import 'package:personal_prod/theme/app_theme.dart';
import 'package:personal_prod/theme/colors.dart';

/// Points secure storage at an in-memory map so nothing touches the platform
/// channel. Without this every `TokenStore` call throws MissingPluginException.
void _useInMemoryStorage() {
  FlutterSecureStoragePlatform.instance =
      TestFlutterSecureStoragePlatform(<String, String>{});
}

/// A service pointed at an unreachable host. Nothing in these tests makes a
/// request; the provider tree just needs a real instance to read.
ApiService _service() {
  final tokens = TokenStore();
  return ApiService(
    tokens: tokens,
    client: ApiClient(
      baseUrl: 'http://localhost:1',
      readAccessToken: () async => tokens.accessToken,
      supplyRefreshToken: () async => false,
    ),
  );
}

Widget _wrap(Widget child, Brightness brightness) {
  return MaterialApp(
    theme: brightness == Brightness.dark ? AppTheme.dark() : AppTheme.light(),
    home: child,
  );
}

/// Wraps a screen that reads providers, which the pages under test now do.
Widget _wrapWithProviders(Widget child, Brightness brightness) {
  final api = _service();
  return MultiProvider(
    providers: [
      Provider<ApiService>.value(value: api),
      ChangeNotifierProvider(create: (_) => AuthProvider(api: api)),
      ChangeNotifierProvider(create: (_) => GoalsProvider(api: api)),
      ChangeNotifierProvider(create: (_) => TasksProvider(api: api)),
    ],
    child: _wrap(child, brightness),
  );
}

Goal _sampleGoal() {
  return Goal.fromJson(const {
    'id': 'goal-1',
    'name': 'Learn Golang',
    'description': 'Build services and learn concurrency.',
    'target_date': '2026-12-15T00:00:00Z',
    'progress': 35,
    'task_count': 20,
    'completed_task_count': 7,
  });
}

Task _sampleTask() {
  return Task.fromJson(const {
    'id': 'task-1',
    'title': 'Brand Identity Design',
    'schedule_time': '2026-10-03T14:00:00Z',
    'complete_time': '0001-01-01T00:00:00Z',
    'status': 'pending',
    'goal_id': 'goal-1',
  });
}

void main() {
  setUp(_useInMemoryStorage);

  group('theme wiring', () {
    testWidgets('AppColors extension is registered on both themes', (
      tester,
    ) async {
      for (final brightness in Brightness.values) {
        late AppColors resolved;
        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (context) {
                resolved = context.colors;
                return const SizedBox.shrink();
              },
            ),
            brightness,
          ),
        );
        expect(
          resolved,
          isNotNull,
          reason: 'context.colors returned null in $brightness. A ThemeExtension '
              'that is never passed to ThemeData.extensions is silently absent, '
              'so the accessor throws rather than falling back.',
        );
      }
    });

    testWidgets('light and dark expose genuinely different token values', (
      tester,
    ) async {
      expect(AppColors.light.bgPage, isNot(AppColors.dark.bgPage));
      expect(AppColors.light.bgSurface, isNot(AppColors.dark.bgSurface));
      expect(AppColors.light.textPrimary, isNot(AppColors.dark.textPrimary));
      expect(AppColors.light.accentSolid, isNot(AppColors.dark.accentSolid));
    });

    testWidgets('a widget reading a token builds without throwing', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(FirstPage(onGetStarted: () {}), Brightness.light),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('every screen builds in both appearances', () {
    final screens = <String, Widget Function()>{
      'onboarding': () => FirstPage(onGetStarted: () {}),
      'add goal': () => const AddGoalPage(),
      'goals list': () => const GoalsPage(),
      'tasks list': () => const TasksPage(),
      'profile': () => const ProfilePage(),
      'circular progress': () => const CustomCircularProgress(),
      'task row': () => TaskTile(task: _sampleTask(), onToggle: (_) {}),
      'goal card': () => GoalCard(goal: _sampleGoal(), category: GoalCategory.accent),
    };

    for (final entry in screens.entries) {
      for (final brightness in Brightness.values) {
        testWidgets('${entry.key} in $brightness', (tester) async {
          await tester.pumpWidget(
            _wrapWithProviders(entry.value(), brightness),
          );
          expect(
            tester.takeException(),
            isNull,
            reason: '${entry.key} threw while building in $brightness',
          );
        });
      }
    }
  });

  group('api payload parsing', () {
    test('task with no completion time reports as incomplete', () {
      final task = _sampleTask();
      expect(task.isCompleted, isFalse);
      expect(task.completeTime, isNull);
      expect(task.goalId, 'goal-1');
    });

    test('goal progress is read as an integer percentage', () {
      final goal = _sampleGoal();
      expect(goal.progress, 35);
      expect(goal.completedTaskCount, 7);
      expect(goal.taskCount, 20);
    });

    test('missing fields fall back instead of throwing', () {
      final goal = Goal.fromJson(const {'id': 'goal-2'});
      expect(goal.name, isEmpty);
      expect(goal.progress, 0);
    });
  });

  group('semantic tier never leaks primitives into widgets', () {
    testWidgets('goal card category resolves solid, subtle and text', (
      tester,
    ) async {
      for (final brightness in Brightness.values) {
        for (final category in GoalCategory.values) {
          late AppColors colors;
          await tester.pumpWidget(
            _wrap(
              Builder(
                builder: (context) {
                  colors = context.colors;
                  return const SizedBox.shrink();
                },
              ),
              brightness,
            ),
          );
          expect(category.solid(colors), isNotNull);
          expect(category.subtle(colors), isNotNull);
          expect(category.text(colors), isNotNull);
        }
      }
    });
  });

  group('app root', () {
    testWidgets('with no stored session the login screen is shown', (
      tester,
    ) async {
      // Neither notification nor realtime service is initialised here: the test
      // only asserts the gate, and calling init() would reach platform channels.
      await tester.pumpWidget(
        FinchApp(
          service: _service(),
          notifications: NotificationService(),
          realtime: RealtimeService(
            baseUrl: 'http://localhost:1',
            readAccessToken: () async => null,
          ),
        ),
      );
      await tester.pump();
      // The gate starts on a spinner while bootstrap reads storage.
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      expect(find.text('Welcome back'), findsOneWidget);
    });
  });
}