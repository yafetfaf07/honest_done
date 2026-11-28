import 'package:flutter_test/flutter_test.dart';

import 'package:personal_prod/services/notification_service.dart';

void main() {
  group('notification ids', () {
    test('are stable for the same task uuid', () {
      // Rescheduling must replace the pending alarm rather than stack a second
      // one, which depends on the id being identical between runs.
      final first = notificationIdFor('8b1f2c3d-4e5a-6b7c-8d9e-0f1a2b3c4d5e');
      final second = notificationIdFor('8b1f2c3d-4e5a-6b7c-8d9e-0f1a2b3c4d5e');

      expect(first, second);
    });

    test('differ between tasks', () {
      expect(
        notificationIdFor('task-a'),
        isNot(notificationIdFor('task-b')),
      );
    });

    test('stay inside the 32-bit range Android expects', () {
      for (final id in [
        'a',
        'task-a',
        '8b1f2c3d-4e5a-6b7c-8d9e-0f1a2b3c4d5e',
      ]) {
        final value = notificationIdFor(id);
        expect(value, greaterThan(0));
        expect(value, lessThanOrEqualTo(0xffffffff));
      }
    });

    test('never produce zero, which Android treats as unset', () {
      // The empty uuid hashes to the FNV-1a offset basis, not 0; the guard in
      // notificationIdFor is belt-and-braces for an input that does hash to 0.
      expect(notificationIdFor(''), isNot(0));
    });
  });
}
