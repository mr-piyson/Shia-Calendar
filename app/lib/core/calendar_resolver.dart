import 'calendar_models.dart';

class CalendarResolver {
  const CalendarResolver(this.months);

  final List<MonthRecord> months;

  HijriDate? gregorianToHijri(DateTime gregorian) {
    final day = DateTime(gregorian.year, gregorian.month, gregorian.day);
    MonthRecord? containing;
    for (final month in sortedMonths) {
      final start = DateTime(
        month.gregorianStart.year,
        month.gregorianStart.month,
        month.gregorianStart.day,
      );
      if (!day.isBefore(start)) {
        containing = month;
      } else {
        break;
      }
    }
    if (containing == null) {
      return null;
    }
    final offset = day.difference(DateTime(
      containing.gregorianStart.year,
      containing.gregorianStart.month,
      containing.gregorianStart.day,
    )).inDays;
    if (offset >= lengthOf(containing)) {
      return null;
    }
    return HijriDate(
      containing.hijri.year,
      containing.hijri.month,
      containing.hijri.day + offset,
    );
  }

  DateTime? hijriToGregorian(HijriDate hijri) {
    for (final month in sortedMonths) {
      if (month.hijri.year == hijri.year &&
          month.hijri.month == hijri.month) {
        final offset = hijri.day - month.hijri.day;
        if (offset < 0 || offset >= lengthOf(month)) {
          return null;
        }
        return DateTime(
          month.gregorianStart.year,
          month.gregorianStart.month,
          month.gregorianStart.day + offset,
        );
      }
    }
    return null;
  }

  String monthStatus(HijriDate hijri) {
    for (final month in sortedMonths) {
      if (month.hijri.year == hijri.year &&
          month.hijri.month == hijri.month) {
        return month.status;
      }
    }
    return 'missing';
  }

  CalendarToday today(DateTime now, {required bool afterMaghrib}) {
    var hijri = gregorianToHijri(now);
    if (hijri == null) {
      throw StateError('No Hijri month covers ${now.toIso8601String()}');
    }
    final status = monthStatus(hijri);
    var isNight = false;
    if (afterMaghrib) {
      isNight = true;
      final next = hijriToGregorian(
        HijriDate(hijri.year, hijri.month, hijri.day + 1),
      );
      if (next != null) {
        hijri = gregorianToHijri(next) ?? hijri;
      } else {
        final month = monthContaining(hijri);
        if (month != null) {
          final nextMonth = nextMonthAfter(month);
          if (nextMonth != null) {
            hijri = HijriDate(
              nextMonth.hijri.year,
              nextMonth.hijri.month,
              nextMonth.hijri.day,
            );
          }
        }
      }
    }
    return CalendarToday(hijri: hijri, status: status, isNight: isNight);
  }

  List<MonthRecord> get sortedMonths {
    final copy = [...months];
    copy.sort((a, b) => a.gregorianStart.compareTo(b.gregorianStart));
    return copy;
  }

  int lengthOf(MonthRecord month) {
    final sorted = sortedMonths;
    final index = sorted.indexWhere(
      (item) =>
          item.hijri.year == month.hijri.year &&
          item.hijri.month == month.hijri.month,
    );
    if (index >= 0 && index + 1 < sorted.length) {
      return sorted[index + 1].gregorianStart
          .difference(month.gregorianStart)
          .inDays;
    }
    return 30;
  }

  MonthRecord? monthContaining(HijriDate hijri) {
    for (final month in sortedMonths) {
      if (month.hijri.year == hijri.year &&
          month.hijri.month == hijri.month) {
        return month;
      }
    }
    return null;
  }

  MonthRecord? nextMonthAfter(MonthRecord month) {
    final sorted = sortedMonths;
    final index = sorted.indexWhere(
      (item) =>
          item.hijri.year == month.hijri.year &&
          item.hijri.month == month.hijri.month,
    );
    return index >= 0 && index + 1 < sorted.length
        ? sorted[index + 1]
        : null;
  }

  List<HijriDate> qudsDays(int hijriYear) {
    final ramadanStart = hijriToGregorian(HijriDate(hijriYear, 9, 1));
    if (ramadanStart == null) {
      return const [];
    }
    final ramadanEnd = hijriToGregorian(HijriDate(hijriYear, 9, 30));
    var lastDay = ramadanEnd;
    if (lastDay == null) {
      final shawwalStart = hijriToGregorian(HijriDate(hijriYear, 10, 1));
      if (shawwalStart == null) {
        return const [];
      }
      lastDay = shawwalStart.subtract(const Duration(days: 1));
    }
    var candidate = lastDay;
    while (candidate.weekday != DateTime.friday) {
      candidate = candidate.subtract(const Duration(days: 1));
    }
    return [gregorianToHijri(candidate)!];
  }
}
