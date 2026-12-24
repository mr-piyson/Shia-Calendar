import 'calendar_models.dart';

class ReligiousEvent {
  const ReligiousEvent({
    required this.id,
    required this.hijriMonth,
    required this.hijriDay,
    required this.kind,
    required this.nightBefore,
    required this.variant,
    required this.titleAr,
    required this.titleEn,
  });

  final String id;
  final int hijriMonth;
  final int hijriDay;
  final String kind;
  final bool nightBefore;
  final bool variant;
  final String titleAr;
  final String titleEn;

  HijriDate hijriDate(int year) => HijriDate(year, hijriMonth, hijriDay);
}

List<ReligiousEvent> eventsForDay(
  List<ReligiousEvent> events,
  HijriDate hijri,
) {
  return events.where((event) {
    if (event.hijriMonth != hijri.month) {
      return false;
    }
    if (event.nightBefore) {
      return event.hijriDay == hijri.day + 1;
    }
    return event.hijriDay == hijri.day;
  }).toList();
}
