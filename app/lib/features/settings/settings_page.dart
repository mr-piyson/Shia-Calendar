import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_controller.dart';
import '../../data/sync_override_service.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  String syncStatus = '';
  bool syncing = false;

  Future<void> syncOverrides() async {
    if (syncing) {
      return;
    }
    setState(() {
      syncing = true;
      syncStatus = 'جارٍ التحقق من التحديثات';
    });
    const url = String.fromEnvironment('OVERRIDES_URL');
    const publicKey = String.fromEnvironment('OVERRIDES_PUBLIC_KEY');
    final service = SyncOverrideService(
      url: url,
      publicKeyBase64: publicKey,
    );
    try {
      final result = await service.sync();
      if (!mounted) {
        return;
      }
      setState(() {
        syncStatus = result.error ??
            'تم التحقق من النسخة ${result.version ?? 0}';
      });
      if (result.version != null) {
        ref.invalidate(calendarDataProvider);
      }
    } finally {
      service.close();
      if (mounted) {
        setState(() => syncing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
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
          const Divider(),
          ListTile(
            leading: const Icon(Icons.cloud_sync_outlined),
            title: const Text('تحديث بدايات الشهور'),
            subtitle: Text(
              syncStatus.isEmpty
                  ? 'يتحقق عند الضغط من ملف إعلان موقّع'
                  : syncStatus,
            ),
            trailing: syncing
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            onTap: syncing ? null : syncOverrides,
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
