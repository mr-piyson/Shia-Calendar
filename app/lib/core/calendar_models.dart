class HijriDate {
  const HijriDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  @override
  String toString() => '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is HijriDate &&
      year == other.year &&
      month == other.month &&
      day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);
}

class MonthRecord {
  const MonthRecord({
    required this.profileId,
    required this.hijri,
    required this.gregorianStart,
    required this.status,
  });

  final String profileId;
  final HijriDate hijri;
  final DateTime gregorianStart;
  final String status;
}

class CalendarToday {
  const CalendarToday({
    required this.hijri,
    required this.status,
    required this.isNight,
  });

  final HijriDate hijri;
  final String status;
  final bool isNight;
}
