import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_controller.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final controller = ref.read(appSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        children: [
          Semantics(
            label: 'المظهر الداكن',
            child: SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('المظهر الداكن'),
              value: settings.darkMode,
              onChanged: controller.setDarkMode,
            ),
          ),
          Semantics(
            label: 'نص كبير',
            child: SwitchListTile(
              secondary: const Icon(Icons.text_fields),
              title: const Text('نص كبير'),
              value: settings.largeText,
              onChanged: controller.setLargeText,
            ),
          ),
          Semantics(
            label: 'اللغة العربية',
            child: SwitchListTile(
              secondary: const Icon(Icons.language),
              title: const Text('العربية'),
              subtitle: const Text('Arabic'),
              value: settings.arabic,
              onChanged: controller.setArabic,
            ),
          ),
          const Divider(),
          Semantics(
            label: 'تفعيل التنبيهات',
            child: SwitchListTile(
              secondary: const Icon(Icons.notifications_outlined),
              title: const Text('التنبيهات'),
              subtitle: const Text('الصلاة والمناسبات والليالي'),
              value: settings.notificationsEnabled,
              onChanged: controller.setNotificationsEnabled,
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.access_time),
            title: const Text('تنبيهات الصلاة'),
            value: settings.prayersEnabled,
            onChanged: settings.notificationsEnabled
                ? controller.setPrayersEnabled
                : null,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.event_outlined),
            title: const Text('تنبيهات المناسبات'),
            value: settings.eventsEnabled,
            onChanged: settings.notificationsEnabled
                ? controller.setEventsEnabled
                : null,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.nights_stay_outlined),
            title: const Text('ليالي الاستحباب'),
            value: settings.nightEventsEnabled,
            onChanged: settings.notificationsEnabled
                ? controller.setNightEventsEnabled
                : null,
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: const Text('التنبيه قبل المناسبة'),
            trailing: DropdownButton<int>(
              value: settings.eventLeadMinutes,
              items: const [
                DropdownMenuItem(value: 0, child: Text('في الموعد')),
                DropdownMenuItem(value: 15, child: Text('15 دقيقة')),
                DropdownMenuItem(value: 30, child: Text('30 دقيقة')),
                DropdownMenuItem(value: 60, child: Text('ساعة')),
              ],
              onChanged: settings.notificationsEnabled
                  ? (value) {
                      if (value != null) {
                        controller.setEventLeadMinutes(value);
                      }
                    }
                  : null,
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.volume_off_outlined),
            title: const Text('نغمة هادئة لأيام الاستشهاد'),
            value: settings.quietMartyrdomTone,
            onChanged: settings.notificationsEnabled
                ? controller.setQuietMartyrdomTone
                : null,
          ),
          const ListTile(
            leading: Icon(Icons.location_on_outlined),
            title: Text('المدينة'),
            subtitle: Text('المنامة، البحرين'),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('التواريخ التقديرية'),
            subtitle: Text('أي تاريخ محسوب يكون تقديري حتى الإعلان'),
          ),
        ],
      ),
    );
  }
}
