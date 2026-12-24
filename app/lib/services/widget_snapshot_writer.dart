import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../core/calendar_events.dart';
import '../core/calendar_resolver.dart';
import '../data/calendar_database.dart';
import 'widget_snapshot.dart';

const widgetAppGroupId = 'group.bh.shiacalendar.shia_calendar';

class WidgetSnapshotWriter {
  const WidgetSnapshotWriter();

  Future<void> write({
    required DateTime now,
    required CalendarDatabase database,
    required CalendarResolver resolver,
    required List<ReligiousEvent> events,
  }) async {
    final snapshot = const WidgetSnapshotBuilder().build(
      now: now,
      database: database,
      resolver: resolver,
      events: events,
    );
    final json = snapshot.toJsonString();

    if (!kIsWeb) {
      if (Platform.isIOS) {
        await HomeWidget.setAppGroupId(widgetAppGroupId);
        await HomeWidget.saveWidgetData<String>(
          'widget_snapshot',
          json,
          appGroupId: widgetAppGroupId,
        );
        await HomeWidget.updateWidget(
          iOSName: 'ShiaCalendarWidget',
          qualifiedAndroidName:
              'bh.shiacalendar.shia_calendar.ShiaCalendarWidgetProvider',
        );
      } else if (Platform.isAndroid) {
        await HomeWidget.saveWidgetData<String>('widget_snapshot', json);
        await HomeWidget.updateWidget(
          qualifiedAndroidName:
              'bh.shiacalendar.shia_calendar.ShiaCalendarWidgetProvider',
        );
      }
    }
  }
}
