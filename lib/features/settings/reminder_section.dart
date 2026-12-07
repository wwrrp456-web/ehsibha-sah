import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/common.dart';
import '../../platform/reminder_service.dart';
import '../../progress/progress_controller.dart';

String formatMinutes(int minutes) {
  final h = minutes ~/ 60;
  final m = (minutes % 60).toString().padLeft(2, '0');
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:$m ${h < 12 ? 'ص' : 'م'}';
}

/// التذكير اليومي: مفتاح + وقت. إشعار غير دقيق (بدون إذن منبّهات دقيقة).
class ReminderRows extends ConsumerWidget {
  const ReminderRows({super.key});

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool on) async {
    final settings = ref.read(settingsProvider.notifier);
    final service = ref.read(reminderServiceProvider);
    if (!on) {
      await service.cancel();
      await settings.update((s) => s.copyWith(reminderMinutes: () => null));
      return;
    }
    final granted = await service.requestPermission();
    if (!context.mounted) return;
    if (!granted) {
      showToast(context, 'ما قدرنا نرسل إشعارات. فعّلها من إعدادات الجوال وجرّب مرة ثانية.');
      return;
    }
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 20, minute: 0),
      helpText: 'متى نذكّرك كل يوم؟',
    );
    if (picked == null) return;
    await _setTime(ref, picked.hour * 60 + picked.minute);
  }

  Future<void> _setTime(WidgetRef ref, int minutes) async {
    await ref.read(reminderServiceProvider).schedule(minutes);
    await ref.read(settingsProvider.notifier).update((s) => s.copyWith(reminderMinutes: () => minutes));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final minutes = ref.watch(settingsProvider.select((s) => s.reminderMinutes));
    return Column(children: [
      SwitchListTile(
        key: const ValueKey('reminder-switch'),
        contentPadding: EdgeInsets.zero,
        secondary: const AppIcon(AppIcons.bell),
        title: const Text('تذكير يومي'),
        subtitle: const Text('صفّور يذكّرك بدرسك كل يوم'),
        value: minutes != null,
        onChanged: (v) => _toggle(context, ref, v),
      ),
      if (minutes != null)
        ListTile(
          key: const ValueKey('reminder-time'),
          contentPadding: EdgeInsets.zero,
          leading: const SizedBox(width: 24),
          title: const Text('وقت التذكير'),
          trailing: Text(formatMinutes(minutes), style: context.type.titleSmall),
          onTap: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
              helpText: 'متى نذكّرك كل يوم؟',
            );
            if (picked != null) await _setTime(ref, picked.hour * 60 + picked.minute);
          },
        ),
    ]);
  }
}
