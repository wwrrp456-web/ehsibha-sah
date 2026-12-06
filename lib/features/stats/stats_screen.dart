import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/common.dart';
import '../../progress/progress_controller.dart';

/// إحصائيات أساسية الحين؛ نقاط الضعف والأسبوع والرسوم في المرحلة 5.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(rulesProvider);
    if (rules == null) return const SizedBox.shrink();
    final p = rules.progress;
    final now = ref.watch(clockProvider)();
    final type = context.type;
    final colors = context.colors;

    Widget tile(String value, String label, {Widget? icon}) => Expanded(
          child: SurfaceCard(
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Directionality(textDirection: TextDirection.ltr, child: Text(value, style: type.display)),
                if (icon != null) ...[const SizedBox(width: 4), icon],
              ]),
              Text(label, style: type.caption.copyWith(fontSize: 14), textAlign: TextAlign.center),
            ]),
          ),
        );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Text('إحصائياتي', style: type.headline.copyWith(fontSize: 28)),
          const SizedBox(height: AppSpacing.md),
          Row(children: [
            tile('${p.completedLessons.length}', 'درس مكتمل من ${rules.content.lessonCount}'),
            const SizedBox(width: AppSpacing.sm),
            tile('${p.streak.currentAsOf(now)}', 'أيام السلسلة',
                icon: AppIcon(AppIcons.streak, color: colors.achievement)),
            const SizedBox(width: AppSpacing.sm),
            tile('${p.streak.best}', 'أطول سلسلة'),
          ]),
          const SizedBox(height: AppSpacing.lg),
          Text('الوحدات', style: type.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          for (final u in rules.content.units) ...[
            SurfaceCard(
              child: Row(children: [
                Expanded(child: Text('${u.unitId}. ${u.titleAr}', style: type.body)),
                SizedBox(
                  width: 90,
                  child: ClipRRect(
                    borderRadius: AppRadius.chip,
                    child: LinearProgressIndicator(
                      value: rules.completedCountIn(u) / u.lessons.length,
                      minHeight: AppSizes.progressBar,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text('${rules.completedCountIn(u)}/${u.lessons.length}', style: type.label),
                ),
              ]),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          const SizedBox(height: AppSpacing.md),
          Text('نقاط الضعف والرسوم الأسبوعية توصل في المرحلة 5.',
              style: type.caption.copyWith(fontSize: 14), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
