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
import 'package:personal_prod/state/locale_provider.dart';
import 'package:personal_prod/state/reminders_provider.dart';
import 'package:personal_prod/state/tasks_provider.dart';
import 'package:personal_prod/state/theme_provider.dart';
import 'package:personal_prod/theme/app_theme.dart';
import 'package:personal_prod/theme/colors.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final tokens = TokenStore();
  final notifications = NotificationService();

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

  // Prepare notification channels without blocking the first frame.
  unawaited(notifications.init());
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

/// Web OAuth Client ID from Google Cloud Console (same value as GOOGLE_CLIENT_ID
/// in the Go backend `.env`). Pass via
/// `--dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com`.
const String googleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
  defaultValue: '',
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
        ChangeNotifierProvider(create: (_) => ThemeProvider()..load()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()..load()),
      ],
      child: Builder(
        builder: (context) {
          final themeMode = context.watch<ThemeProvider>().mode;
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Honest Done',
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            builder: (context, child) {
              return ColoredBox(
                color: context.colors.bgPage,
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const SessionCoordinator(child: AuthGate()),
          );
        },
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
      unawaited(_notifications?.requestPermissions());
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
