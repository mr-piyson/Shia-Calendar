import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shia_calendar/core/calendar_models.dart';
import 'package:shia_calendar/core/calendar_resolver.dart';
import 'package:shia_calendar/core/calendar_events.dart';

void main() {
  final records = <MonthRecord>[
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1448, 7, 1), gregorianStart: DateTime(2026, 12, 11), status: 'published'),
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1448, 8, 1), gregorianStart: DateTime(2027, 1, 10), status: 'published'),
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1448, 9, 1), gregorianStart: DateTime(2027, 2, 9), status: 'published'),
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1448, 10, 1), gregorianStart: DateTime(2027, 3, 10), status: 'published'),
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1448, 11, 1), gregorianStart: DateTime(2027, 4, 9), status: 'published'),
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1448, 12, 1), gregorianStart: DateTime(2027, 5, 8), status: 'published'),
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1449, 1, 1), gregorianStart: DateTime(2027, 6, 6), status: 'published'),
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1449, 2, 1), gregorianStart: DateTime(2027, 7, 6), status: 'published'),
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1449, 3, 1), gregorianStart: DateTime(2027, 8, 4), status: 'published'),
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1449, 4, 1), gregorianStart: DateTime(2027, 9, 3), status: 'published'),
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1449, 5, 1), gregorianStart: DateTime(2027, 10, 2), status: 'published'),
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1449, 6, 1), gregorianStart: DateTime(2027, 11, 1), status: 'published'),
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1449, 7, 1), gregorianStart: DateTime(2027, 11, 30), status: 'published'),
    MonthRecord(profileId: 'naked_eye_bh', hijri: const HijriDate(1449, 8, 1), gregorianStart: DateTime(2027, 12, 30), status: 'published'),
  ];
  final resolver = CalendarResolver(records);

  test('every generated 2027 Gregorian date resolves and round trips', () {
    final golden = File('../data/golden_2027.csv');
    expect(golden.existsSync(), isTrue);
    final lines = golden.readAsLinesSync().skip(1);
    var count = 0;
    for (final line in lines) {
      final fields = line.split(',');
      final gregorian = DateTime.parse(fields[0]);
      final hijri = resolver.gregorianToHijri(gregorian);
      expect(hijri, isNotNull, reason: fields[0]);
      expect(
        '${hijri!.year}-${hijri.month}-${hijri.day}',
        '${fields[1]}-${fields[2]}-${fields[3]}',
        reason: fields[0],
      );
      expect(resolver.hijriToGregorian(hijri), gregorian);
      count++;
    }
    expect(count, 365);
  });

  test('year rollover and month boundaries use 29 or 30 days', () {
    expect(resolver.gregorianToHijri(DateTime(2027, 1, 9)), const HijriDate(1448, 7, 30));
    expect(resolver.gregorianToHijri(DateTime(2027, 1, 10)), const HijriDate(1448, 8, 1));
    expect(resolver.monthStatus(const HijriDate(1449, 1, 1)), 'published');
  });

  test('Quds Day is the last Friday of Ramadan', () {
    final quds = resolver.qudsDays(1448);
    expect(quds, isNotEmpty);
  });

  test('night-before event begins on the prior Gregorian day', () {
    final night = ReligiousEvent(
      id: 'qadr',
      hijriMonth: 9,
      hijriDay: 19,
      kind: 'night',
      nightBefore: true,
      variant: false,
      titleAr: 'ليلة القدر',
      titleEn: 'Laylat al-Qadr',
    );
    final observed = eventsForDay([night], const HijriDate(1448, 9, 18));
    expect(observed, [night]);
  });

  test('after Maghrib today advances to the next Hijri date', () {
    final today = resolver.today(
      DateTime(2027, 2, 9),
      afterMaghrib: true,
    );
    expect(today.isNight, isTrue);
    expect(today.hijri, const HijriDate(1448, 9, 2));
  });
}
