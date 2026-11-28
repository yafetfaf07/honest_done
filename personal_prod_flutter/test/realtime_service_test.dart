import 'package:flutter_test/flutter_test.dart';

import 'package:personal_prod/services/realtime_service.dart';

void main() {
  group('websocket endpoint', () {
    RealtimeService serviceFor(String baseUrl) => RealtimeService(
          baseUrl: baseUrl,
          readAccessToken: () async => null,
        );

    test('upgrades http to ws', () {
      // The REST client and the socket share one origin so `adb reverse` and the
      // emulator override keep working with no extra configuration.
      expect(
        serviceFor('http://127.0.0.1:8080').endpoint.toString(),
        'ws://127.0.0.1:8080/api/v1/ws',
      );
    });

    test('upgrades https to wss', () {
      expect(
        serviceFor('https://api.example.com').endpoint.toString(),
        'wss://api.example.com/api/v1/ws',
      );
    });

    test('carries no user id in the query', () {
      // The endpoint is behind AuthMiddleWare, which reads the bearer token from
      // the Authorization header; a user id in the URL would be both redundant
      // and a leak into proxy logs.
      expect(serviceFor('http://127.0.0.1:8080').endpoint.query, isEmpty);
    });
  });

  group('reminder payload', () {
    test('converts utc fields to the device zone', () {
      // The backend sends both timestamps as UTC after the normalisation fix.
      final reminder = RealtimeTaskReminder.fromJson({
        'type': 'task_reminder',
        'task_id': 'task-1',
        'title': 'Write the report',
        'message': 'Task starting in 5 minutes',
        'schedule_time': '2026-10-05T11:00:00Z',
        'timestamp': '2026-10-05T10:55:00Z',
      });

      expect(reminder.taskId, 'task-1');
      expect(reminder.title, 'Write the report');
      expect(reminder.scheduleTime.isUtc, isFalse);
      expect(reminder.scheduleTime.toUtc().hour, 11);
      expect(reminder.timestamp.toUtc().hour, 10);
      expect(reminder.timestamp.toUtc().minute, 55);
    });

    test('falls back when a timestamp is missing or malformed', () {
      final reminder = RealtimeTaskReminder.fromJson({
        'type': 'task_reminder',
        'task_id': 'task-2',
        'title': 'No times',
        'message': 'hello',
        'schedule_time': 'not-a-date',
      });

      expect(reminder.taskId, 'task-2');
      expect(reminder.scheduleTime, isA<DateTime>());
    });
  });
}
