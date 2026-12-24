import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/calendar_models.dart';
import 'features/app_controller.dart';
import 'features/day/day_page.dart';
import 'features/events/events_page.dart';
import 'features/month/month_page.dart';
import 'features/settings/settings_page.dart';
import 'services/notification_adapter.dart';
import 'services/notification_scheduler.dart';
import 'services/widget_snapshot_writer.dart';

void main() {
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final data = ref.watch(calendarDataProvider);
    final brightness =
        settings.darkMode ? Brightness.dark : Brightness.light;
    final theme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF6D2E46),
        brightness: brightness,
      ),
    );

    return Directionality(
      textDirection:
          settings.arabic ? TextDirection.rtl : TextDirection.ltr,
      child: MaterialApp(
        title: 'تقويم شيعة',
        debugShowCheckedModeBanner: false,
        theme: theme,
        darkTheme: theme,
        themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(
                settings.largeText ? 1.25 : 1.0,
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: data.when(
          loading: () => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (error, stack) => Scaffold(
            appBar: AppBar(title: const Text('تقويم شيعة')),
            body: Center(
              child: Semantics(
                label: 'تعذر تحميل بيانات التقويم',
                child: Text(
                  'تعذر تحميل بيانات التقويم',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          data: (calendar) => CalendarShell(calendar: calendar),
        ),
      ),
    );
  }
}

class CalendarShell extends ConsumerStatefulWidget {
  const CalendarShell({super.key, required this.calendar});

  final CalendarData calendar;

  @override
  ConsumerState<CalendarShell> createState() => _CalendarShellState();
}

class _CalendarShellState extends ConsumerState<CalendarShell> {
  int tabIndex = 0;
  late DateTime selectedDay;
  late PageController monthController;
  late int monthIndex;

  @override
  void initState() {
    super.initState();
    ref.read(appSettingsProvider.notifier).load();
    _initializeNotifications();
    _initializeWidgetSnapshot();
    final now = DateTime.now();
    monthIndex = 0;
    for (var i = 0; i < widget.calendar.months.length; i++) {
      final month = widget.calendar.months[i];
      final start = month.gregorianStart;
      final length = widget.calendar.resolver.lengthOf(month);
      final end = start.add(Duration(days: length - 1));
      if (!now.isBefore(start) && !now.isAfter(end)) {
        monthIndex = i;
        break;
      }
    }
    selectedDay = widget.calendar.resolver.hijriToGregorian(
          widget.calendar.resolver.gregorianToHijri(
                DateTime(
                  now.year >= 2027 ? now.year : 2027,
                  now.year >= 2027 ? now.month : 1,
                  now.year >= 2027 ? now.day : 1,
                ),
              ) ??
              const HijriDate(1448, 9, 1),
        ) ??
        widget.calendar.months[monthIndex].gregorianStart;
    monthController = PageController(initialPage: monthIndex);
  }

  Future<void> _initializeNotifications() async {
    if (!kIsWeb && !Platform.isAndroid && !Platform.isIOS) {
      return;
    }
    final settings = ref.read(appSettingsProvider);
    if (!settings.notificationsEnabled) {
      return;
    }
    final adapter = NotificationAdapter();
    await adapter.requestPermissions();

    final prayerTimes = <DateTime, Map<String, int>>{};
    final now = DateTime.now();
    for (var dayOffset = -7; dayOffset <= 45; dayOffset++) {
      final day = DateTime(now.year, now.month, now.day)
          .add(Duration(days: dayOffset));
      final times = widget.calendar.database.loadPrayerTimes(day);
      if (times.isNotEmpty) {
        prayerTimes[day] = times;
      }
    }
    await adapter.reschedule(
      now: now,
      settings: NotificationSettings(
        fajr: settings.prayersEnabled,
        sunrise: settings.prayersEnabled,
        dhuhr: settings.prayersEnabled,
        maghrib: settings.prayersEnabled,
        events: settings.eventsEnabled,
        nightEvents: settings.nightEventsEnabled,
        eventLeadMinutes: settings.eventLeadMinutes,
      ),
      prayerTimes: prayerTimes,
      events: widget.calendar.events,
      months: widget.calendar.months,
    );
  }

  Future<void> _initializeWidgetSnapshot() async {
    await const WidgetSnapshotWriter().write(
      now: DateTime.now(),
      database: widget.calendar.database,
      resolver: widget.calendar.resolver,
      events: widget.calendar.events,
    );
  }

  @override
  void dispose() {
    monthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final pages = [
      PageView.builder(
        controller: monthController,
        itemCount: widget.calendar.months.length,
        onPageChanged: (index) => setState(() => monthIndex = index),
        itemBuilder: (context, index) {
          final month = widget.calendar.months[index];
          return MonthPage(
            month: month,
            resolver: widget.calendar.resolver,
            selectedDay: selectedDay,
            arabic: settings.arabic,
            onSelectDay: (day) => setState(() {
              selectedDay = day;
              tabIndex = 1;
            }),
          );
        },
      ),
      DayPage(
        day: selectedDay,
        resolver: widget.calendar.resolver,
        database: widget.calendar.database,
        events: widget.calendar.events,
      ),
      EventsPage(events: widget.calendar.events),
      const SettingsPage(),
    ];

    return Scaffold(
      body: IndexedStack(index: tabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabIndex,
        onDestinationSelected: (index) => setState(() => tabIndex = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            label: settings.arabic ? 'الشهر' : 'Month',
          ),
          NavigationDestination(
            icon: const Icon(Icons.today_outlined),
            label: settings.arabic ? 'اليوم' : 'Day',
          ),
          NavigationDestination(
            icon: const Icon(Icons.event_note_outlined),
            label: settings.arabic ? 'المناسبات' : 'Events',
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            label: settings.arabic ? 'الإعدادات' : 'Settings',
          ),
        ],
      ),
    );
  }
}
