import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/common.dart';
import '../../progress/models/app_settings.dart';
import '../../progress/progress_controller.dart';
import '../../assistant/ai_provider.dart';
import '../../assistant/api_key_store.dart';
import '../../assistant/assistant_controller.dart';
import '../assistant/key_guide_screen.dart';
import 'backup_section.dart';
import 'reminder_section.dart';
import 'reports_screen.dart';

/// الإعدادات: الوضع الليلي، حجم خط الشرح، والأصوات. الباقي في مراحل لاحقة.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);
    final type = context.type;

    Widget section(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: type.titleSmall.copyWith(color: context.colors.textSecondary)),
            const SizedBox(height: AppSpacing.xs),
            SurfaceCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)),
          ]),
        );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Text('الإعدادات', style: type.headline.copyWith(fontSize: 28)),
          const SizedBox(height: AppSpacing.md),
          section('الشكل', [
            Row(children: [
              const AppIcon(AppIcons.moon),
              const SizedBox(width: AppSpacing.sm),
              Text('الوضع الليلي (Dark Mode)', style: type.body),
            ]),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<AppThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: AppThemeMode.system, label: Text('مثل الجوال')),
                ButtonSegment(value: AppThemeMode.light, label: Text('فاتح')),
                ButtonSegment(value: AppThemeMode.dark, label: Text('داكن')),
              ],
              selected: {s.themeMode},
              onSelectionChanged: (v) => ctrl.update((x) => x.copyWith(themeMode: v.first)),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('حجم خط الشرح', style: type.body),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<LessonTextScale>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: LessonTextScale.small, label: Text('صغير')),
                ButtonSegment(value: LessonTextScale.normal, label: Text('عادي')),
                ButtonSegment(value: LessonTextScale.large, label: Text('كبير')),
                ButtonSegment(value: LessonTextScale.xlarge, label: Text('أكبر')),
              ],
              selected: {s.lessonTextScale},
              onSelectionChanged: (v) => ctrl.update((x) => x.copyWith(lessonTextScale: v.first)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: AppRadius.input,
              ),
              child: Text('كذا بيطلع نص الشرح في الدرس.', style: context.lessonType(s.lessonTextScale).lessonBody),
            ),
          ]),
          section('الأصوات', [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const AppIcon(AppIcons.sound),
              title: const Text('مؤثرات صوتية'),
              subtitle: const Text('صوت خفيف عند الحل الصح وإكمال الدرس'),
              value: s.soundEnabled,
              onChanged: (v) => ctrl.update((x) => x.copyWith(soundEnabled: v)),
            ),
          ]),
          section('المساعد معيار', [
            Builder(builder: (context) {
              final keys = ref.watch(apiKeysProvider).value ?? const <AiProvider, String>{};
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const AppIcon(AppIcons.key),
                title: const Text('مفاتيح المساعد'),
                subtitle: keys.isEmpty
                    ? const Text('ما انضاف. اضغط وجهّز مفتاح Gemini المجاني بدقيقتين')
                    : Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          [for (final e in keys.entries) '${e.key.label}: ${ApiKeyStore.mask(e.value)}'].join('\n'),
                          textAlign: TextAlign.right,
                        ),
                      ),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const KeyGuideScreen())),
              );
            }),
          ]),
          section('التذكير', [const ReminderRows()]),
          section('النسخة الاحتياطية', [const BackupRows()]),
          section('البلاغات', [
            Builder(builder: (context) {
              final count = ref.watch(reportsProvider).length;
              return ListTile(
                key: const ValueKey('reports-row'),
                contentPadding: EdgeInsets.zero,
                leading: const AppIcon(AppIcons.report),
                title: const Text('بلاغات الأخطاء'),
                subtitle: Text(count == 0 ? 'ما فيه بلاغات' : '$count محفوظ على جوالك'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ReportsScreen())),
              );
            }),
          ]),
          Center(child: Text('احسبها صح · نسخة تجريبية 0.5', style: type.caption)),
        ],
      ),
    );
  }
}
