import '../core/calendar_events.dart';
import '../core/calendar_models.dart';

class NotificationSettings {
  const NotificationSettings({
    this.fajr = true,
    this.sunrise = true,
    this.dhuhr = true,
    this.maghrib = true,
    this.events = true,
    this.nightEvents = true,
    this.eventLeadMinutes = 30,
  });

  final bool fajr;
  final bool sunrise;
  final bool dhuhr;
  final bool maghrib;
  final bool events;
  final bool nightEvents;
  final int eventLeadMinutes;
}

class ScheduledNotification {
  const ScheduledNotification({
    required this.id,
    required this.kind,
    required this.date,
    required this.title,
    required this.body,
  });

  final int id;
  final String kind;
  final DateTime date;
  final String title;
  final String body;
}

int stableNotificationId(String key) {
  var hash = 0x811c9dc5;
  for (final codeUnit in key.codeUnits) {
    hash ^= codeUnit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}

List<ScheduledNotification> buildNotificationQueue({
  required DateTime now,
  required NotificationSettings settings,
  required Map<DateTime, Map<String, int>> prayerTimes,
  required List<ReligiousEvent> events,
  required List<MonthRecord> months,
  bool ios = false,
}) {
  final candidates = <ScheduledNotification>[];
  final keyToItem = <String, ScheduledNotification>{};

  final latestPrayerDate = prayerTimes.keys.isEmpty
      ? now
      : prayerTimes.keys.reduce(
          (a, b) => a.isAfter(b) ? a : b,
        );

  for (final entry in prayerTimes.entries) {
    final day = entry.key;
    final prayers = entry.value;
    final prayerNames = <String, String>{
      'fajr': 'الفجر',
      'sunrise': 'الشروق',
      'dhuhr': 'الظهر',
      'maghrib': 'المغرب',
    };
    for (final enabled in [
      ('fajr', settings.fajr),
      ('sunrise', settings.sunrise),
      ('dhuhr', settings.dhuhr),
      ('maghrib', settings.maghrib),
    ]) {
      if (!enabled.$2) {
        continue;
      }
      final minutes = prayers[enabled.$1];
      if (minutes == null) {
        continue;
      }
      final date = DateTime(
        day.year,
        day.month,
        day.day,
        minutes ~/ 60,
        minutes % 60,
      );
      if (!date.isAfter(now)) {
        continue;
      }
      final key = 'prayer:${enabled.$1}:${day.year}-${day.month}-${day.day}';
      final item = ScheduledNotification(
        id: stableNotificationId(key),
        kind: 'prayer',
        date: date,
        title: prayerNames[enabled.$1]!,
        body: 'حان وقت ${prayerNames[enabled.$1]}',
      );
      keyToItem.putIfAbsent(key, () => item);
      candidates.add(keyToItem[key]!);
    }
  }

  for (final month in months) {
    for (final event in events) {
      if (!settings.events && !(event.nightBefore && settings.nightEvents)) {
        continue;
      }
      if (event.nightBefore && !settings.nightEvents) {
        continue;
      }

      final monthLength = _monthLength(month, months);
      if (event.hijriDay > monthLength) {
        continue;
      }
      final observanceDay = month.gregorianStart.add(
        Duration(days: event.hijriDay - 1),
      );
      var date = observanceDay.subtract(
        Duration(minutes: settings.eventLeadMinutes),
      );
      if (event.nightBefore) {
        final nightDay = observanceDay.subtract(const Duration(days: 1));
        final maghrib = prayerTimes.entries
            .where((entry) =>
                entry.key.year == nightDay.year &&
                entry.key.month == nightDay.month &&
                entry.key.day == nightDay.day)
            .map((entry) => entry.value['maghrib'])
            .firstOrNull;
        if (maghrib == null) {
          date = nightDay;
        } else {
          date = DateTime(
            nightDay.year,
            nightDay.month,
            nightDay.day,
            maghrib ~/ 60,
            maghrib % 60,
          ).subtract(Duration(minutes: settings.eventLeadMinutes));
        }
      }
      if (!date.isAfter(now)) {
        continue;
      }
      final key =
          'event:${event.id}:${date.year}-${date.month}-${date.day}';
      final item = ScheduledNotification(
        id: stableNotificationId(key),
        kind: event.nightBefore ? 'night' : 'event',
        date: date,
        title: event.titleAr,
        body: event.variant ? 'على رواية' : 'تذكير بالمناسبة',
      );
      candidates.add(item);
    }
  }

  candidates.sort((a, b) => a.date.compareTo(b.date));
  final unique = <int, ScheduledNotification>{};
  for (final item in candidates) {
    unique.putIfAbsent(item.id, () => item);
  }
  final sorted = unique.values.toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  if (!ios) {
    return sorted;
  }

  final prayer = sorted
      .where((item) => item.kind == 'prayer')
      .take(54)
      .toList();
  final eventsOnly = sorted
      .where((item) => item.kind != 'prayer')
      .take(10)
      .toList();
  final combined = [...prayer, ...eventsOnly]
    ..sort((a, b) => a.date.compareTo(b.date));
  if (combined.length < 64) {
    final finalNoticeDate = latestPrayerDate.add(const Duration(days: 14));
    combined.add(ScheduledNotification(
      id: stableNotificationId('open-app:${finalNoticeDate.toIso8601String()}'),
      kind: 'open_app',
      date: finalNoticeDate,
      title: 'افتح التطبيق',
      body: 'افتح التطبيق للحفاظ على استمرار التذكيرات',
    ));
  }
  return combined.take(64).toList();
}

int _monthLength(MonthRecord month, List<MonthRecord> months) {
  final sorted = [...months]
    ..sort((a, b) => a.gregorianStart.compareTo(b.gregorianStart));
  final index = sorted.indexWhere((item) =>
      item.hijri.year == month.hijri.year &&
      item.hijri.month == month.hijri.month);
  if (index >= 0 && index + 1 < sorted.length) {
    return sorted[index + 1]
        .gregorianStart
        .difference(month.gregorianStart)
        .inDays;
  }
  return 30;
}
