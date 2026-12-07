import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/common.dart';
import '../../progress/progress_controller.dart';
import '../../progress/weak_spots.dart';
import '../lesson/lesson_navigation.dart';

/// الإحصائيات (التصميم 06-stats): الأرقام، نقاط الضعف، الأسبوع، الوحدات ودرجات الاختبارات.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  // DateTime.weekday: 1 = الاثنين ... 7 = الأحد
  static const _letters = {1: 'ن', 2: 'ث', 3: 'ر', 4: 'خ', 5: 'ج', 6: 'س', 7: 'ح'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(rulesProvider);
    if (rules == null) return const SizedBox.shrink();
    final p = rules.progress;
    final now = ref.watch(clockProvider)();
    final type = context.type;
    final colors = context.colors;
    final scheme = Theme.of(context).colorScheme;
    final weak = computeWeakSpots(rules.content, p);
    final week = weekActivity(p, now);
    final maxCount = week.fold<int>(1, (m, d) => d.count > m ? d.count : m);
    final accuracy = p.exerciseAccuracy;

    Widget tile(String value, String label, {Widget? icon, Key? key}) => Expanded(
          child: SurfaceCard(
            key: key,
            child: Column(children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Directionality(textDirection: TextDirection.ltr, child: Text(value, style: type.display)),
                  if (icon != null) ...[const SizedBox(width: 4), icon],
                ]),
              ),
              Text(label, style: type.caption.copyWith(fontSize: 14), textAlign: TextAlign.center),
            ]),
          ),
        );

    Widget heading(String title, [String? hint]) => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
          child: Row(children: [
            Text(title, style: type.titleSmall),
            const Spacer(),
            if (hint != null) Text(hint, style: type.caption),
          ]),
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
            tile('${p.streak.currentAsOf(now)}', 'أيام السلسلة (الأطول ${p.streak.best})',
                icon: AppIcon(AppIcons.streak, color: colors.achievement)),
            const SizedBox(width: AppSpacing.sm),
            tile(accuracy == null ? '—' : '${(accuracy * 100).round()}%', 'دقّة التمارين', key: const ValueKey('stat-accuracy')),
          ]),
          heading('نقاط الضعف', 'من أخطائك'),
          if (weak.isEmpty)
            SurfaceCard(
              key: const ValueKey('weak-empty'),
              child: Text('ما عندك نقاط ضعف الحين. كمّل دروسك وبنعرض هنا اللي يحتاج مراجعة.', style: type.body),
            ),
          for (final w in weak) ...[
            SurfaceCard(
              key: ValueKey('weak-${w.lesson.id}'),
              child: Row(children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: colors.wrongContainer, borderRadius: AppRadius.button),
                  child: Icon(Icons.track_changes, color: colors.wrong),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(w.lesson.titleAr, style: type.titleSmall),
                    Text(_reason(w), style: type.caption.copyWith(fontSize: 14)),
                  ]),
                ),
                FilledButton.tonal(
                  key: ValueKey('review-${w.lesson.id}'),
                  onPressed: () => openLesson(context, ref, w.lesson),
                  child: const Text('راجع'),
                ),
              ]),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          heading('هالأسبوع', 'تمارين محلولة'),
          SurfaceCard(
            key: const ValueKey('week-chart'),
            child: SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final d in week)
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (d.count > 0)
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text('${d.count}', style: type.label),
                            ),
                          const SizedBox(height: 4),
                          Container(
                            width: 22,
                            height: d.count == 0 ? 4 : 12 + 80 * d.count / maxCount,
                            decoration: BoxDecoration(
                              color: d.count == 0 ? scheme.surfaceContainerHighest : scheme.primary,
                              borderRadius: AppRadius.chip,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(d.day.year == now.year && d.day.month == now.month && d.day.day == now.day
                                  ? 'اليوم'
                                  : _letters[d.day.weekday]!,
                              style: type.caption),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          heading('الوحدات'),
          for (final u in rules.content.units) ...[
            SurfaceCard(
              child: Column(children: [
                Row(children: [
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
                if (p.unitTests[u.unitId] case final t?)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Row(children: [
                      Text('اختبار الوحدة', style: type.caption),
                      const Spacer(),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text('أفضل نتيجة ${t.bestScore}/${t.total} · ${t.attempts} ${t.attempts == 1 ? 'محاولة' : 'محاولات'}',
                            key: ValueKey('unit-score-${u.unitId}'), style: type.label),
                      ),
                      if (t.passed) ...[
                        const SizedBox(width: 4),
                        // النجمة للإنجاز: عنبري.
                        AppIcon(AppIcons.star, size: 18, color: colors.achievement),
                      ],
                    ]),
                  ),
              ]),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ],
      ),
    );
  }

  static String _reason(WeakSpot w) {
    final parts = [
      if (w.exerciseMistakes > 0) '${w.exerciseMistakes} ${w.exerciseMistakes == 1 ? 'محاولة غلط' : 'محاولات غلط'} في التمارين',
      if (w.unitTestWrong) 'غلطت في سؤال منه باختبار الوحدة ${w.lesson.unitId}',
    ];
    return parts.join(' · ');
  }
}
