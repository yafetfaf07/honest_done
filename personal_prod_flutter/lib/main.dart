import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:personal_prod/api/api_client.dart';
import 'package:personal_prod/api/api_service.dart';
import 'package:personal_prod/api/token_store.dart';
import 'package:personal_prod/pages/auth_gate.dart';
import 'package:personal_prod/services/notification_service.dart';
import 'package:personal_prod/services/realtime_service.dart';
import 'package:personal_prod/state/auth_provider.dart';
import 'package:personal_prod/state/goals_provider.dart';
import 'package:personal_prod/state/insights_provider.dart';
import 'package:personal_prod/state/reminders_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';
import 'package:personal_prod/theme/app_theme.dart';
import 'package:personal_prod/theme/colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokens = TokenStore();
  await tokens.load();

  // Reminder channels. Initialised before the first frame so an alarm can be
  // re-registered as soon as the task list loads, and so the permission
  // prompts appear in the context of a signed-in user rather than a cold start.
  final notifications = NotificationService();
  await notifications.init();

  final realtime = RealtimeService(
    baseUrl: apiBaseUrl,
    readAccessToken: () async => tokens.accessToken,
  );

  // The refresh supplier has to point back at the service that owns the client,
  // so the reference is captured lazily instead of at construction.
  late final ApiService service;
  service = ApiService(
    tokens: tokens,
    client: ApiClient(
      baseUrl: apiBaseUrl,
      readAccessToken: () async => tokens.accessToken,
      supplyRefreshToken: () => service.refresh(),
    ),
  );

  runApp(
    FinchApp(
      service: service,
      notifications: notifications,
      realtime: realtime,
    ),
  );
}

/// Backend origin.
///
/// Defaults to loopback, which a physical Android device reaches through
/// `adb reverse tcp:8080 tcp:8080`. Override it per run when needed, for example
/// `--dart-define=API_BASE_URL=http://10.0.2.2:8080` for the emulator, or the
/// host's LAN address for a device on the same network.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8080',
);

class FinchApp extends StatelessWidget {
  const FinchApp({
    super.key,
    required this.service,
    required this.notifications,
    required this.realtime,
  });

  final ApiService service;
  final NotificationService notifications;
  final RealtimeService realtime;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiService>.value(value: service),
        Provider<NotificationService>.value(value: notifications),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(api: service)..bootstrap(),
        ),
        // Goals and tasks are only meaningful while signed in, but the providers
        // are cheap to construct and hold no data until loaded.
        ChangeNotifierProvider(create: (_) => GoalsProvider(api: service)),
        ChangeNotifierProvider(create: (_) => InsightsProvider(api: service)),
        ChangeNotifierProvider(
          create: (_) =>
              TasksProvider(api: service, notifications: notifications),
        ),
        // Surfaces a reminder pushed over the socket while the app is open.
        ChangeNotifierProvider(
          create: (_) => RemindersProvider(realtime: realtime),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Forge',
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.light,
        builder: (context, child) {
          // Keep the session gate above the theme's brightness: the splash
          // screen must follow the system theme in both modes.
          return ColoredBox(
            color: context.colors.bgPage,
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const SessionCoordinator(child: AuthGate()),
      ),
    );
  }
}

/// Opens and closes the socket and the on-device alarms as the session changes.
///
/// Both channels are session-scoped: a signed-out user must not receive another
/// account's reminders, and alarms registered by a previous account have to be
/// cleared on sign-out.
class SessionCoordinator extends StatefulWidget {
  const SessionCoordinator({super.key, required this.child});

  final Widget child;

  @override
  State<SessionCoordinator> createState() => _SessionCoordinatorState();
}

class _SessionCoordinatorState extends State<SessionCoordinator> {
  AuthProvider? _auth;

  // Captured from context rather than looked up during the async teardown, so
  // no BuildContext is used across an await.
  RemindersProvider? _reminders;
  NotificationService? _notifications;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reminders = context.read<RemindersProvider>();
    _notifications = context.read<NotificationService>();

    final auth = context.read<AuthProvider>();
    if (identical(auth, _auth)) return;
    _auth?.removeListener(_sync);
    _auth = auth..addListener(_sync);
    _sync();
  }

  void _sync() {
    final auth = _auth;
    final reminders = _reminders;
    if (auth == null || reminders == null || !mounted) return;

    if (auth.isSignedIn) {
      unawaited(reminders.connect());
    } else {
      unawaited(_teardown());
    }
  }

  Future<void> _teardown() async {
    await _reminders?.disconnect();
    await _notifications?.cancelAll();
  }

  @override
  void dispose() {
    _auth?.removeListener(_sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
