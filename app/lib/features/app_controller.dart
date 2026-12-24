import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/calendar_models.dart';
import '../core/calendar_resolver.dart';
import '../core/calendar_events.dart';
import '../data/calendar_database.dart';

class CalendarData {
  const CalendarData({
    required this.database,
    required this.months,
    required this.resolver,
    required this.events,
  });

  final CalendarDatabase database;
  final List<MonthRecord> months;
  final CalendarResolver resolver;
  final List<ReligiousEvent> events;
}

final calendarDataProvider = FutureProvider<CalendarData>((ref) async {
  final database = await CalendarDatabase.openBundled();
  ref.onDispose(database.close);
  final months = database.loadMonths();
  return CalendarData(
    database: database,
    months: months,
    resolver: CalendarResolver(months),
    events: database.loadEvents(),
  );
});

class AppSettings {
  const AppSettings({
    this.darkMode = false,
    this.largeText = false,
    this.arabic = true,
  });

  final bool darkMode;
  final bool largeText;
  final bool arabic;

  AppSettings copyWith({
    bool? darkMode,
    bool? largeText,
    bool? arabic,
  }) {
    return AppSettings(
      darkMode: darkMode ?? this.darkMode,
      largeText: largeText ?? this.largeText,
      arabic: arabic ?? this.arabic,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => const AppSettings();

  Future<void> load() async {
    SharedPreferences preferences;
    try {
      preferences = await SharedPreferences.getInstance();
    } catch (_) {
      return;
    }
    state = AppSettings(
      darkMode: preferences.getBool('dark_mode') ?? false,
      largeText: preferences.getBool('large_text') ?? false,
      arabic: preferences.getBool('arabic') ?? true,
    );
  }

  Future<void> setDarkMode(bool value) async {
    state = state.copyWith(darkMode: value);
    try {
      (await SharedPreferences.getInstance()).setBool('dark_mode', value);
    } catch (_) {}
  }

  Future<void> setLargeText(bool value) async {
    state = state.copyWith(largeText: value);
    try {
      (await SharedPreferences.getInstance()).setBool('large_text', value);
    } catch (_) {}
  }

  Future<void> setArabic(bool value) async {
    state = state.copyWith(arabic: value);
    try {
      (await SharedPreferences.getInstance()).setBool('arabic', value);
    } catch (_) {}
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettings>(
  AppSettingsNotifier.new,
);
