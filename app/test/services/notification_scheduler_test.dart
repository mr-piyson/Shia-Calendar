import 'package:flutter_test/flutter_test.dart';
import 'package:shia_calendar/core/calendar_events.dart';
import 'package:shia_calendar/core/calendar_models.dart';
import 'package:shia_calendar/services/notification_scheduler.dart';

void main() {
  final months = [
    MonthRecord(
      profileId: 'naked_eye_bh',
      hijri: const HijriDate(1449, 9, 1),
      gregorianStart: DateTime(2027, 2, 9),
      status: 'published',
    ),
    MonthRecord(
      profileId: 'naked_eye_bh',
      hijri: const HijriDate(1449, 10, 1),
      gregorianStart: DateTime(2027, 3, 10),
      status: 'published',
    ),
  ];

  test('stable IDs do not duplicate across rescheduling', () {
    final first = stableNotificationId('prayer:fajr:2027-2-9');
    final second = stableNotificationId('prayer:fajr:2027-2-9');
    expect(first, second);
  });

  test('night-before event uses Maghrib on the prior evening', () {
    final night = ReligiousEvent(
      id: 'qadr-19',
      hijriMonth: 9,
      hijriDay: 19,
      kind: 'night',
      nightBefore: true,
      variant: false,
      titleAr: 'ليلة القدر 19',
      titleEn: 'Laylat al-Qadr 19',
    );
    final queue = buildNotificationQueue(
      now: DateTime(2027, 2, 1),
      settings: const NotificationSettings(),
      prayerTimes: {
        for (var day = 9; day <= 28; day++)
          DateTime(2027, 2, day): {
            'maghrib': 17 * 60 + 38,
          },
      },
      events: [night],
      months: months,
    );
    final scheduled = queue.where((item) => item.kind == 'night').first;
    expect(scheduled.date.day, 26);
  });

  test('iOS queue never exceeds 64 entries', () {
    final prayerTimes = <DateTime, Map<String, int>>{};
    for (var day = 1; day <= 60; day++) {
      prayerTimes[DateTime(2027, 2, day)] = {
        'fajr': 300,
        'sunrise': 360,
        'dhuhr': 720,
        'maghrib': 1050,
      };
    }
    final queue = buildNotificationQueue(
      now: DateTime(2027, 1, 1),
      settings: const NotificationSettings(),
      prayerTimes: prayerTimes,
      events: const [],
      months: months,
      ios: true,
    );
    expect(queue.length, lessThanOrEqualTo(64));
  });

  test('past prayer times are excluded', () {
    final queue = buildNotificationQueue(
      now: DateTime(2027, 2, 9, 12),
      settings: const NotificationSettings(),
      prayerTimes: {
        DateTime(2027, 2, 9): {
          'fajr': 300,
          'dhuhr': 720,
          'maghrib': 1050,
        },
      },
      events: const [],
      months: months,
    );
    expect(queue.every((item) => item.date.isAfter(DateTime(2027, 2, 9, 12))), isTrue);
  });
}
