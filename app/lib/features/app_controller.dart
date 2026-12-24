import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import '../core/calendar_models.dart';
import '../core/calendar_resolver.dart';
import '../core/calendar_events.dart';
import '../data/calendar_database.dart';
import '../data/override_store.dart';
import '../data/sync_override_service.dart';
import '../core/override_merge.dart';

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
  var months = database.loadMonths();

  const overridesUrl = String.fromEnvironment('OVERRIDES_URL');
  const overridesPublicKey =
      String.fromEnvironment('OVERRIDES_PUBLIC_KEY');
  if (overridesUrl.isNotEmpty && overridesPublicKey.isNotEmpty) {
    final sync = SyncOverrideService(
      url: overridesUrl,
      publicKeyBase64: overridesPublicKey,
    );
    try {
      await sync.sync();
    } finally {
      sync.close();
    }
  }

  final overrideStore = await OverrideStore.open();
  try {
    final storedJson = overrideStore.json;
    if (storedJson != null) {
      final decoded = jsonDecode(storedJson);
      if (decoded is Map) {
        final merged = const OverrideMerge().mergeMonths(
          months,
          Map<String, dynamic>.from(decoded),
        );
        if (merged != null) {
          months = merged;
        }
      }
    }
  } catch (_) {
    // A local override database must never prevent the bundled calendar
    // from loading.
  } finally {
    overrideStore.close();
  }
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
    this.notificationsEnabled = true,
    this.prayersEnabled = true,
    this.eventsEnabled = true,
    this.nightEventsEnabled = true,
    this.eventLeadMinutes = 30,
    this.quietMartyrdomTone = true,
  });

  final bool darkMode;
  final bool largeText;
  final bool arabic;
  final bool notificationsEnabled;
  final bool prayersEnabled;
  final bool eventsEnabled;
  final bool nightEventsEnabled;
  final int eventLeadMinutes;
  final bool quietMartyrdomTone;

  AppSettings copyWith({
    bool? darkMode,
    bool? largeText,
    bool? arabic,
    bool? notificationsEnabled,
    bool? prayersEnabled,
    bool? eventsEnabled,
    bool? nightEventsEnabled,
    int? eventLeadMinutes,
    bool? quietMartyrdomTone,
  }) {
    return AppSettings(
      darkMode: darkMode ?? this.darkMode,
      largeText: largeText ?? this.largeText,
      arabic: arabic ?? this.arabic,
      notificationsEnabled:
          notificationsEnabled ?? this.notificationsEnabled,
      prayersEnabled: prayersEnabled ?? this.prayersEnabled,
      eventsEnabled: eventsEnabled ?? this.eventsEnabled,
      nightEventsEnabled:
          nightEventsEnabled ?? this.nightEventsEnabled,
      eventLeadMinutes: eventLeadMinutes ?? this.eventLeadMinutes,
      quietMartyrdomTone:
          quietMartyrdomTone ?? this.quietMartyrdomTone,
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
      notificationsEnabled:
          preferences.getBool('notifications_enabled') ?? true,
      prayersEnabled: preferences.getBool('prayers_enabled') ?? true,
      eventsEnabled: preferences.getBool('events_enabled') ?? true,
      nightEventsEnabled:
          preferences.getBool('night_events_enabled') ?? true,
      eventLeadMinutes:
          preferences.getInt('event_lead_minutes') ?? 30,
      quietMartyrdomTone:
          preferences.getBool('quiet_martyrdom_tone') ?? true,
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

  Future<void> setNotificationsEnabled(bool value) async {
    state = state.copyWith(notificationsEnabled: value);
    try {
      (await SharedPreferences.getInstance())
          .setBool('notifications_enabled', value);
    } catch (_) {}
  }

  Future<void> setPrayersEnabled(bool value) async {
    state = state.copyWith(prayersEnabled: value);
    try {
      (await SharedPreferences.getInstance())
          .setBool('prayers_enabled', value);
    } catch (_) {}
  }

  Future<void> setEventsEnabled(bool value) async {
    state = state.copyWith(eventsEnabled: value);
    try {
      (await SharedPreferences.getInstance())
          .setBool('events_enabled', value);
    } catch (_) {}
  }

  Future<void> setNightEventsEnabled(bool value) async {
    state = state.copyWith(nightEventsEnabled: value);
    try {
      (await SharedPreferences.getInstance())
          .setBool('night_events_enabled', value);
    } catch (_) {}
  }

  Future<void> setEventLeadMinutes(int value) async {
    state = state.copyWith(eventLeadMinutes: value);
    try {
      (await SharedPreferences.getInstance())
          .setInt('event_lead_minutes', value);
    } catch (_) {}
  }

  Future<void> setQuietMartyrdomTone(bool value) async {
    state = state.copyWith(quietMartyrdomTone: value);
    try {
      (await SharedPreferences.getInstance())
          .setBool('quiet_martyrdom_tone', value);
    } catch (_) {}
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettings>(
  AppSettingsNotifier.new,
);
