import 'package:material_ui/material_ui.dart';

import '../../core/calendar_events.dart';
import '../../core/calendar_resolver.dart';
import '../../data/calendar_database.dart';

class DayPage extends StatelessWidget {
  const DayPage({
    super.key,
    required this.day,
    required this.resolver,
    required this.database,
    required this.events,
  });

  final DateTime day;
  final CalendarResolver resolver;
  final CalendarDatabase database;
  final List<ReligiousEvent> events;

  static String _time(int minutes) {
    final hour = minutes ~/ 60;
    final minute = minutes % 60;
    final period = hour >= 12 ? 'م' : 'ص';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    return '${displayHour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
  }

  @override
  Widget build(BuildContext context) {
    final hijri = resolver.gregorianToHijri(day);
    final prayers = database.loadPrayerTimes(day);
    final dayEvents = hijri == null
        ? const <ReligiousEvent>[]
        : eventsForDay(events, hijri);
    final status = hijri == null ? null : resolver.monthStatus(hijri);
    final estimated = status == 'estimated';
    final night = prayers['maghrib'] != null
        ? DateTime(day.year, day.month, day.day,
                prayers['maghrib']! ~/ 60, prayers['maghrib']! % 60)
            .isBefore(DateTime.now())
        : false;

    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          header: true,
          label: 'عرض اليوم',
          child: const Text('اليوم'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    night && hijri != null
                        ? 'ليلة ${hijri.day + 1} ${hijri.month}'
                        : hijri == null
                            ? 'التاريخ الهجري غير متاح'
                            : '${hijri.day} / ${hijri.month} / ${hijri.year}',
                    textAlign: TextAlign.right,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
                    textAlign: TextAlign.right,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (estimated)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'تقديري',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('مواقيت الصلاة', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          _PrayerRow(label: 'الفجر', minutes: prayers['fajr']),
          _PrayerRow(label: 'الشروق', minutes: prayers['sunrise']),
          _PrayerRow(label: 'الظهر', minutes: prayers['dhuhr']),
          _PrayerRow(label: 'المغرب', minutes: prayers['maghrib']),
          const SizedBox(height: 16),
          Text('المناسبات', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (dayEvents.isEmpty)
            const Card(
              child: ListTile(
                title: Text('لا مناسبات مسجلة لهذا اليوم'),
              ),
            )
          else
            ...dayEvents.map(
              (event) => Card(
                child: ListTile(
                  leading: Icon(
                    event.kind == 'martyrdom'
                        ? Icons.dark_mode_outlined
                        : event.kind == 'eid'
                            ? Icons.celebration_outlined
                            : Icons.event_outlined,
                  ),
                  title: Text(event.titleAr),
                  subtitle: event.variant ? const Text('على رواية') : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({required this.label, required this.minutes});

  final String label;
  final int? minutes;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(label),
        trailing: Text(
          minutes == null ? 'غير متاح' : DayPage._time(minutes!),
          semanticsLabel: minutes == null
              ? 'غير متاح'
              : DayPage._time(minutes!),
        ),
      ),
    );
  }
}
