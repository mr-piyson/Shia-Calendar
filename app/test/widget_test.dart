import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:shia_calendar/core/calendar_models.dart';
import 'package:shia_calendar/core/calendar_resolver.dart';
import 'package:shia_calendar/data/calendar_database.dart';
import 'package:shia_calendar/features/app_controller.dart';
import 'package:shia_calendar/main.dart';

CalendarData sampleData() {
  final database = sqlite3.openInMemory();
  final months = [
    MonthRecord(
      profileId: 'naked_eye_bh',
      hijri: const HijriDate(1448, 7, 1),
      gregorianStart: DateTime(2026, 12, 11),
      status: 'published',
    ),
    MonthRecord(
      profileId: 'naked_eye_bh',
      hijri: const HijriDate(1448, 8, 1),
      gregorianStart: DateTime(2027, 1, 10),
      status: 'published',
    ),
  ];
  return CalendarData(
    database: CalendarDatabase(database),
    months: months,
    resolver: CalendarResolver(months),
    events: const [],
  );
}

void main() {
  testWidgets('Phase 3 shell shows Arabic RTL navigation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          calendarDataProvider.overrideWith((ref) async => sampleData()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('الشهر'), findsOneWidget);
    expect(find.text('اليوم'), findsOneWidget);
    expect(find.text('المناسبات'), findsOneWidget);
    expect(find.text('الإعدادات'), findsOneWidget);
  });

  testWidgets('settings tab opens and large text switch works', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          calendarDataProvider.overrideWith((ref) async => sampleData()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();

    expect(find.text('نص كبير'), findsOneWidget);
    await tester.tap(find.text('نص كبير'));
    await tester.pump();
  });
}
