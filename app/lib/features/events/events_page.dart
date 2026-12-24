import 'package:material_ui/material_ui.dart';

import '../../core/calendar_events.dart';

class EventsPage extends StatefulWidget {
  const EventsPage({
    super.key,
    required this.events,
  });

  final List<ReligiousEvent> events;

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.events.where((event) {
      final normalized = query.trim();
      if (normalized.isEmpty) {
        return true;
      }
      return event.titleAr.contains(normalized) ||
          event.titleEn.toLowerCase().contains(normalized.toLowerCase());
    }).toList()
      ..sort((a, b) {
        final monthCompare = a.hijriMonth.compareTo(b.hijriMonth);
        return monthCompare != 0
            ? monthCompare
            : a.hijriDay.compareTo(b.hijriDay);
      });

    return Scaffold(
      appBar: AppBar(
        title: const Text('المناسبات'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Semantics(
              label: 'البحث في المناسبات',
              child: TextField(
                onChanged: (value) => setState(() => query = value),
                textAlign: TextAlign.right,
                decoration: const InputDecoration(
                  hintText: 'ابحث عن مناسبة',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('لا توجد نتائج'))
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final event = filtered[index];
                      return Semantics(
                        label:
                            '${event.titleAr}، ${event.hijriMonth}/${event.hijriDay}',
                        child: ListTile(
                          leading: _eventIcon(event.kind),
                          title: Text(
                            event.titleAr,
                            textAlign: TextAlign.right,
                          ),
                          subtitle: Text(
                            '${event.hijriMonth} / ${event.hijriDay}'
                            '${event.variant ? ' - على رواية' : ''}'
                            '${event.nightBefore ? ' - ليلة قبل المناسبة' : ''}',
                            textAlign: TextAlign.right,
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

  Widget _eventIcon(String kind) {
    switch (kind) {
      case 'martyrdom':
        return const Icon(Icons.dark_mode_outlined);
      case 'eid':
        return const Icon(Icons.celebration_outlined);
      case 'birth':
        return const Icon(Icons.cake_outlined);
      case 'night':
        return const Icon(Icons.nights_stay_outlined);
      default:
        return const Icon(Icons.event_outlined);
    }
  }
}
