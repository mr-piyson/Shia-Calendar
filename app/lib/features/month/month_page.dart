import 'package:material_ui/material_ui.dart';

import '../../core/calendar_models.dart';
import '../../core/calendar_resolver.dart';

class MonthPage extends StatelessWidget {
  const MonthPage({
    super.key,
    required this.month,
    required this.resolver,
    required this.selectedDay,
    required this.onSelectDay,
    required this.arabic,
  });

  final MonthRecord month;
  final CalendarResolver resolver;
  final DateTime selectedDay;
  final ValueChanged<DateTime> onSelectDay;
  final bool arabic;

  static const arabicMonths = [
    '', 'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى',
    'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
  ];

  static const englishGregorianMonths = [
    '', 'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  @override
  Widget build(BuildContext context) {
    final length = resolver.lengthOf(month);
    final startOffset = month.gregorianStart.weekday % 7;
    final cells = length + startOffset;
    final today = DateTime.now();
    final titleAr =
        '${arabicMonths[month.hijri.month]} ${month.hijri.year} هـ';
    final titleEn =
        '${englishGregorianMonths[month.gregorianStart.month]} ${month.gregorianStart.year}';

    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          header: true,
          label: '$titleAr، $titleEn',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(titleAr, style: Theme.of(context).textTheme.titleMedium),
              Text(titleEn, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          Row(
            children: const [
              Expanded(child: Center(child: Text('س'))),
              Expanded(child: Center(child: Text('ح'))),
              Expanded(child: Center(child: Text('ن'))),
              Expanded(child: Center(child: Text('ث'))),
              Expanded(child: Center(child: Text('ر'))),
              Expanded(child: Center(child: Text('خ'))),
              Expanded(child: Center(child: Text('ج'))),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 0.92,
              ),
              itemCount: ((cells + 6) ~/ 7) * 7,
              itemBuilder: (context, index) {
                if (index < startOffset) {
                  return const SizedBox.shrink();
                }
                final dayNumber = index - startOffset + 1;
                if (dayNumber > length) {
                  return const SizedBox.shrink();
                }
                final day = month.gregorianStart.add(
                  Duration(days: dayNumber - 1),
                );
                final hijri = resolver.gregorianToHijri(day);
                final isSelected =
                    day.year == selectedDay.year &&
                    day.month == selectedDay.month &&
                    day.day == selectedDay.day;
                final isToday =
                    day.year == today.year &&
                    day.month == today.month &&
                    day.day == today.day;
                return Semantics(
                  button: true,
                  label:
                      '${hijri?.day ?? dayNumber} ${arabicMonths[month.hijri.month]}، $dayNumber ${englishGregorianMonths[day.month]}',
                  selected: isSelected,
                  child: InkWell(
                    onTap: () => onSelectDay(day),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primaryContainer
                            : null,
                        border: isToday
                            ? Border.all(
                                color: Theme.of(context).colorScheme.primary,
                                width: 2,
                              )
                            : null,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${hijri?.day ?? dayNumber}',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '$dayNumber',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
