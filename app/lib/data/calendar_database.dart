import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../core/calendar_models.dart';
import '../core/calendar_events.dart';

class CalendarDatabase {
  CalendarDatabase(this.database);

  final Database database;

  static Future<CalendarDatabase> openBundled() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/calendar.db');
    if (!await file.exists()) {
      final bytes = await rootBundle.load('assets/calendar.db');
      await file.writeAsBytes(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        flush: true,
      );
    }
    return CalendarDatabase(sqlite3.open(file.path));
  }

  List<MonthRecord> loadMonths({String profile = 'naked_eye_bh'}) {
    final rows = database.select(
      'SELECT h_year, h_month, g_start, status '
      'FROM month WHERE profile_id = ? '
      'ORDER BY g_start',
      [profile],
    );
    return rows.map((row) {
      final hYear = row['h_year'] as int;
      final hMonth = row['h_month'] as int;
      return MonthRecord(
        profileId: profile,
        hijri: HijriDate(hYear, hMonth, 1),
        gregorianStart: DateTime.parse(row['g_start'] as String),
        status: row['status'] as String,
      );
    }).toList();
  }

  List<ReligiousEvent> loadEvents() {
    final rows = database.select(
      'SELECT id, h_month, h_day, kind, night_before, variant, '
      'title_ar, title_en FROM event',
    );
    return rows.map((row) {
      return ReligiousEvent(
        id: row['id'] as String,
        hijriMonth: row['h_month'] as int,
        hijriDay: row['h_day'] as int,
        kind: row['kind'] as String,
        nightBefore: (row['night_before'] as int) == 1,
        variant: (row['variant'] as int) == 1,
        titleAr: row['title_ar'] as String,
        titleEn: (row['title_en'] as String?) ?? '',
      );
    }).toList();
  }

  Map<String, int> loadPrayerTimes(DateTime day) {
    ResultSet rows;
    try {
      rows = database.select(
        'SELECT fajr, sunrise, dhuhr, maghrib FROM prayer '
        'WHERE city = ? AND g_date = ?',
        ['Manama', day.toIso8601String().substring(0, 10)],
      );
    } on SqliteException {
      return const {};
    }
    final row = rows.firstOrNull;
    if (row == null) {
      return const {};
    }
    return {
      'fajr': row['fajr'] as int,
      'sunrise': row['sunrise'] as int,
      'dhuhr': row['dhuhr'] as int,
      'maghrib': row['maghrib'] as int,
    };
  }

  void close() => database.close();
}
