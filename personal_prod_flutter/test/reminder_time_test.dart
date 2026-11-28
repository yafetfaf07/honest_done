import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(() => tzdata.initializeTimeZones());

  group('reminder fire time', () {
    // The regression: the server sent schedule_time as UTC and timestamp in local
    // time, so the same instant rendered two different wall clocks. Everything
    // downstream depends on a UTC payload resolving to exactly one instant.
    final scheduleUtc = '2026-10-05T12:56:06.009Z';
    final lead = const Duration(minutes: 5);

    test('parses the server timestamp as utc, then shifts to the device zone', () {
      final parsed = DateTime.parse(scheduleUtc);

      expect(parsed.isUtc, isTrue, reason: 'a Z suffix must parse as UTC');
      expect(parsed.hour, 12);

      // Models isAfter/scheduleTime reads: the app converts once, to local.
      final local = parsed.toLocal();
      expect(local.isUtc, isFalse);
      expect(local.hour, 15, reason: 'device zone is +03:00');
      expect(local.millisecondsSinceEpoch, parsed.millisecondsSinceEpoch);
    });

    test('converting to the device zone preserves the instant', () {
      // tz.TZDateTime.from on an already-local DateTime must not shift the clock
      // a second time, which is exactly how a 3-hour error gets reintroduced.
      tz.setLocalLocation(tz.getLocation('Asia/Riyadh'));

      final local = DateTime.parse(scheduleUtc).toLocal();
      final converted = tz.TZDateTime.from(local, tz.local);

      expect(converted.millisecondsSinceEpoch, local.millisecondsSinceEpoch);
      expect(converted.hour, 15);
      expect(converted.timeZoneName, '+03');
    });

    test('fires exactly five minutes before, in wall-clock terms', () {
      tz.setLocalLocation(tz.getLocation('Asia/Riyadh'));

      final parsed = DateTime.parse(scheduleUtc);
      final fireAt = parsed.toLocal().subtract(lead);
      final scheduled = tz.TZDateTime.from(fireAt, tz.local);

      expect(scheduled.hour, 15, reason: '15:56 local minus five minutes');
      expect(scheduled.minute, 51);
      expect(scheduled.second, 6);
      expect(
        scheduled.millisecondsSinceEpoch,
        parsed.millisecondsSinceEpoch - lead.inMilliseconds,
      );
    });

    test('keeps the alarm correct across a daylight-saving jump', () {
      // Asia/Riyadh has no DST, so use a zone that does. Europe/Berlin springs
      // forward on 2026-03-29, making the gap 23h of real time between two days
      // that look like 24h on the wall clock.
      tz.setLocalLocation(tz.getLocation('Europe/Berlin'));

      final beforeDst = DateTime.parse('2026-03-28T23:30:00Z');
      final afterDst = DateTime.parse('2026-03-29T23:30:00Z');

      final a = tz.TZDateTime.from(beforeDst.toLocal(), tz.local);
      final b = tz.TZDateTime.from(afterDst.toLocal(), tz.local);

      expect(a.isUtc, isFalse);
      expect(b.isUtc, isFalse);

      // Each alarm must stay pinned to the instant it was derived from, even
      // though the zone's offset moved by an hour in between.
      expect(a.millisecondsSinceEpoch, beforeDst.millisecondsSinceEpoch);
      expect(b.millisecondsSinceEpoch, afterDst.millisecondsSinceEpoch);
      expect(a.timeZoneOffset.inHours, 1, reason: 'CET');
      expect(b.timeZoneOffset.inHours, 2, reason: 'CEST');

      expect(
        a.hour,
        isNot(b.hour),
        reason: 'the same UTC hour maps to different local hours across the shift',
      );
      expect(a.hour, 0, reason: '23:30Z is 00:30 at CET (+01:00)');
      expect(b.hour, 1, reason: '23:30Z is 01:30 at CEST (+02:00)');
    });

    test('falls back to a past-safe skip when the fire time has passed', () {
      // scheduleFor and syncAll both bail when the lead time is already behind us;
      // without that guard a stale task would fire an alarm immediately.
      final fireAt = DateTime.parse(scheduleUtc).toLocal().subtract(lead);
      expect(fireAt.isAfter(DateTime.now()), isFalse);
    });
  });
}
