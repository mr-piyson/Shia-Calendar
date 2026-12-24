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
          const ListTile(
            leading: Icon(Icons.notifications_outlined),
            title: Text('التنبيهات'),
            subtitle: Text('ستتوفر جدولة التنبيهات في المرحلة التالية'),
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
