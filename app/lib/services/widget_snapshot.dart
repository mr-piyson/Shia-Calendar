import 'dart:convert';

import '../core/calendar_events.dart';
import '../core/calendar_resolver.dart';
import '../data/calendar_database.dart';

class WidgetSnapshot {
  const WidgetSnapshot({
    required this.generatedAt,
    required this.entries,
  });

  final DateTime generatedAt;
  final List<WidgetSnapshotEntry> entries;

  Map<String, dynamic> toJson() => {
        'generated_at': generatedAt.toUtc().toIso8601String(),
        'entries': entries.map((entry) => entry.toJson()).toList(),
      };

  String toJsonString() => jsonEncode(toJson());

  factory WidgetSnapshot.fromJson(Map<String, dynamic> json) {
    final entries = (json['entries'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((entry) => WidgetSnapshotEntry.fromJson(
              Map<String, dynamic>.from(entry),
            ))
        .toList();
    return WidgetSnapshot(
      generatedAt: DateTime.parse(json['generated_at'] as String),
      entries: entries,
    );
  }

  bool get isStale =>
      DateTime.now().toUtc().difference(generatedAt.toUtc()) >
      const Duration(hours: 24);

  WidgetSnapshotEntry? entryFor(DateTime now) {
    WidgetSnapshotEntry? candidate;
    for (final entry in entries) {
      final date = DateTime.parse(entry.date);
      if (date.isAfter(now) || date.isAtSameMomentAs(now)) {
        candidate ??= entry;
        break;
      }
    }
    return candidate;
  }
}

class WidgetSnapshotEntry {
  const WidgetSnapshotEntry({
    required this.date,
    required this.hijri,
    required this.status,
    required this.prayerTimes,
    required this.nextPrayer,
    required this.eventTitle,
  });

  final String date;
  final String hijri;
  final String status;
  final Map<String, int> prayerTimes;
  final String? nextPrayer;
  final String? eventTitle;

  Map<String, dynamic> toJson() => {
        'date': date,
        'hijri': hijri,
        'status': status,
        'prayer_times': prayerTimes,
        'next_prayer': nextPrayer,
        'event_title': eventTitle,
      };

  factory WidgetSnapshotEntry.fromJson(Map<String, dynamic> json) {
    final prayerTimes = Map<String, dynamic>.from(
      json['prayer_times'] as Map? ?? const {},
    );
    return WidgetSnapshotEntry(
      date: json['date'] as String,
      hijri: json['hijri'] as String,
      status: json['status'] as String,
      prayerTimes: prayerTimes.map(
        (key, value) => MapEntry(key, value as int),
      ),
      nextPrayer: json['next_prayer'] as String?,
      eventTitle: json['event_title'] as String?,
    );
  }
}

class WidgetSnapshotBuilder {
  const WidgetSnapshotBuilder();

  WidgetSnapshot build({
    required DateTime now,
    required CalendarDatabase database,
    required CalendarResolver resolver,
    required List<ReligiousEvent> events,
  }) {
    final entries = <WidgetSnapshotEntry>[];
    final first = DateTime(now.year, now.month, now.day);

    for (var offset = 0; offset < 30; offset++) {
      final day = first.add(Duration(days: offset));
      final hijri = resolver.gregorianToHijri(day);
      final prayerTimes = database.loadPrayerTimes(day);
      final dayEvents = hijri == null
          ? const <ReligiousEvent>[]
          : eventsForDay(events, hijri);
      final status = hijri == null ? 'missing' : resolver.monthStatus(hijri);
      final nextPrayer = _nextPrayer(day, now, prayerTimes);
      entries.add(WidgetSnapshotEntry(
        date: day.toIso8601String().substring(0, 10),
        hijri: hijri == null
            ? ''
            : '${hijri.day}/${hijri.month}/${hijri.year}',
        status: status,
        prayerTimes: prayerTimes,
        nextPrayer: nextPrayer,
        eventTitle: dayEvents.isEmpty ? null : dayEvents.first.titleAr,
      ));
    }

    return WidgetSnapshot(generatedAt: now.toUtc(), entries: entries);
  }

  String? _nextPrayer(
    DateTime day,
    DateTime now,
    Map<String, int> prayerTimes,
  ) {
    for (final entry in const [
      ('fajr', 'الفجر'),
      ('sunrise', 'الشروق'),
      ('dhuhr', 'الظهر'),
      ('maghrib', 'المغرب'),
    ]) {
      final minutes = prayerTimes[entry.$1];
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
      if (date.isAfter(now)) {
        return '${entry.$2} ${_formatTime(minutes)}';
      }
    }
    return null;
  }

  String _formatTime(int minutes) {
    final hour = minutes ~/ 60;
    final minute = minutes % 60;
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final period = hour >= 12 ? 'م' : 'ص';
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }
}
