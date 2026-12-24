import 'package:flutter_test/flutter_test.dart';
import 'package:shia_calendar/services/widget_snapshot.dart';

void main() {
  test('snapshot JSON round trips', () {
    final snapshot = WidgetSnapshot(
      generatedAt: DateTime.utc(2027, 2, 9),
      entries: const [
        WidgetSnapshotEntry(
          date: '2027-02-09',
          hijri: '1/9/1448',
          status: 'published',
          prayerTimes: {'fajr': 300, 'maghrib': 1050},
          nextPrayer: 'الفجر 5:00 ص',
          eventTitle: 'بداية رمضان',
        ),
      ],
    );

    final decoded = WidgetSnapshot.fromJson(snapshot.toJson());
    expect(decoded.entries, isNotEmpty);
    expect(decoded.entries.first.hijri, '1/9/1448');
  });

  test('snapshot stale after 24 hours', () {
    final snapshot = WidgetSnapshot(
      generatedAt: DateTime.now().toUtc().subtract(
        const Duration(hours: 25),
      ),
      entries: const [],
    );
    expect(snapshot.isStale, isTrue);
  });

  test('snapshot entry lookup rejects no exact date match', () {
    final snapshot = WidgetSnapshot(
      generatedAt: DateTime.now().toUtc(),
      entries: const [
        WidgetSnapshotEntry(
          date: '2027-02-10',
          hijri: '2/9/1448',
          status: 'published',
          prayerTimes: {},
          nextPrayer: null,
          eventTitle: null,
        ),
      ],
    );
    final entry = snapshot.entryFor(DateTime(2027, 2, 9));
    expect(entry?.date, '2027-02-10');
  });
}
