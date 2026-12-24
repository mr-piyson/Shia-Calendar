import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/calendar_events.dart';
import '../core/calendar_models.dart';
import 'notification_scheduler.dart';

class NotificationAdapter {
  NotificationAdapter();

  final plugin = FlutterLocalNotificationsPlugin();
  bool initialized = false;

  Future<void> initialize() async {
    if (initialized) {
      return;
    }
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Bahrain'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: android,
      iOS: ios,
    );
    await plugin.initialize(settings: settings);
    initialized = true;
  }

  Future<bool> requestPermissions() async {
    await initialize();
    if (!kIsWeb && Platform.isAndroid) {
      final android = plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();
      return granted ?? false;
    }
    if (!kIsWeb && Platform.isIOS) {
      final ios = plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }
    return false;
  }

  Future<void> reschedule({
    required DateTime now,
    required NotificationSettings settings,
    required Map<DateTime, Map<String, int>> prayerTimes,
    required List<ReligiousEvent> events,
    required List<MonthRecord> months,
  }) async {
    await initialize();
    await plugin.cancelAll();

    final ios = !kIsWeb && Platform.isIOS;
    final queue = buildNotificationQueue(
      now: now,
      settings: settings,
      prayerTimes: prayerTimes,
      events: events,
      months: months,
      ios: ios,
    );

    for (final item in queue) {
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          item.kind == 'prayer'
              ? 'prayer_times'
              : item.kind == 'night'
                  ? 'night_observances'
                  : 'religious_events',
          item.kind == 'prayer'
              ? 'Prayer times'
              : item.kind == 'night'
                  ? 'Night observances'
                  : 'Religious events',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      );
      await plugin.zonedSchedule(
        id: item.id,
        title: item.title,
        body: item.body,
        scheduledDate: tz.TZDateTime.from(item.date, tz.local),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '${item.kind}:${item.id}',
      );
    }
  }
}
