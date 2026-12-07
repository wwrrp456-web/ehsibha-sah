import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/common.dart';
import '../../progress/models/progress.dart';
import '../../progress/progress_controller.dart';
import '../../progress/progression_rules.dart';
import '../../review/spaced_review.dart';
import '../lesson/lesson_navigation.dart';
import '../maps/maps_screen.dart';
import '../review/review_screen.dart';
import '../placement/placement_screen.dart';
import '../quiz/unit_test_screen.dart';

/// الرئيسية: صفّور يرحّب، السلسلة (آخر 7 أيام)، وبطاقة «كمّل درسك».
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(rulesProvider);
    final progress = ref.watch(progressProvider);
    final now = ref.watch(clockProvider)();
    if (rules == null) return const SizedBox.shrink();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _Header(streak: progress.streak, now: now),
        if (progress.completedLessons.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, AppSpacing.screenPadding, AppSpacing.screenPadding, 0),
            child: _ReviewCard(progress: progress, now: now),
          ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: _NextStepCard(rules: rules),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.streak, required this.now});

  final StreakState streak;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final type = context.type;
    final current = streak.currentAsOf(now);
    final doneToday = streak.lastActiveDay == dayKey(now);
    final message = doneToday
        ? 'خلّصت درس اليوم، كفو! سلسلتك $current ${_days(current)}.'
        : current > 0
            ? 'سلسلتك $current ${_days(current)}. حل درس اليوم عشان ما تنقطع.'
            : 'أهلاً فيك! درس واحد اليوم يبدأ سلسلتك.';

    return Container(
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(AppRadius.xl)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding, AppSpacing.md, AppSpacing.screenPadding, AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset('assets/brand/icon-512.png', width: 36, height: 36),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text('احسبها صح', style: type.title),
                  const Spacer(),
                  _StreakChip(count: current),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(now.hour < 12 ? 'صباح الخير!' : 'مساء الخير!', style: type.display),
              const SizedBox(height: AppSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Character(CharacterKind.saffour, CharacterMood.welcome, size: AppSizes.characterMd),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(child: SpeechBubble(child: Text(message))),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _WeekRow(streak: streak, now: now),
            ],
          ),
        ),
      ),
    );
  }

  static String _days(int n) => n == 1 ? 'يوم' : (n == 2 ? 'يومين' : (n <= 10 ? 'أيام' : 'يوم'));
}

class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: 'السلسلة $count',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: AppRadius.chip),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // الشعلة من لحظات الإنجاز، فلونها عنبري (قاعدة الهوية).
            AppIcon(AppIcons.streak, color: count > 0 ? colors.achievement : colors.textDisabled),
            const SizedBox(width: 6),
            Text('$count', style: context.type.titleSmall),
          ],
        ),
      ),
    );
  }
}

/// آخر 7 أيام، واليوم في الآخر (يسار في RTL).
class _WeekRow extends StatelessWidget {
  const _WeekRow({required this.streak, required this.now});

  final StreakState streak;
  final DateTime now;

  // DateTime.weekday: 1 = الاثنين ... 7 = الأحد
  static const _letters = {1: 'ن', 2: 'ث', 3: 'ر', 4: 'خ', 5: 'ج', 6: 'س', 7: 'ح'};

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.colors;
    final active = streak.activeDays.toSet();
    final today = DateTime(now.year, now.month, now.day);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 6; i >= 0; i--)
          Builder(builder: (context) {
            final day = today.subtract(Duration(days: i));
            final done = active.contains(dayKey(day));
            final isToday = i == 0;
            Widget dot;
            if (done) {
              dot = CircleAvatar(
                radius: 18,
                backgroundColor: isToday ? colors.achievement : scheme.primary,
                child: AppIcon(AppIcons.correct, size: 20, color: isToday ? colors.onAchievement : scheme.onPrimary),
              );
            } else if (isToday) {
              dot = Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: colors.achievement, width: 2)),
              );
            } else {
              dot = CircleAvatar(radius: 18, backgroundColor: scheme.surface.withValues(alpha: 0.6));
            }
            return Column(
              children: [
                dot,
                const SizedBox(height: 4),
                Text(isToday ? 'اليوم' : _letters[day.weekday]!,
                    style: context.type.caption.copyWith(fontWeight: isToday ? FontWeight.w700 : null)),
              ],
            );
          }),
      ],
    );
  }
}

class _NextStepCard extends ConsumerWidget {
  const _NextStepCard({required this.rules});

  final ProgressionRules rules;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.type;
    final colors = context.colors;
    final step = rules.nextStep();

    switch (step) {
      case PlacementStep():
        final first = rules.content.units.first.lessons.first;
        return SurfaceCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('نبدأ من الصفر؟', style: type.headline),
              const SizedBox(height: AppSpacing.xs),
              Text('اختبار قصير (12 سؤال) نعرف منه من وين تبدأ. أو ابدأ من أول درس: ${first.titleAr}.', style: type.body),
              const SizedBox(height: AppSpacing.lg),
              _PrimaryButton(label: 'حدّد مستواي', onPressed: () => openPlacement(context)),
              const SizedBox(height: AppSpacing.xs),
              TextButton(onPressed: () => openLesson(context, ref, first), child: const Text('ابدأ أول درس')),
            ],
          ),
        );
      case LessonStep(:final lesson):
        final unit = rules.content.unit(lesson.unitId)!;
        final done = rules.completedCountIn(unit);
        final total = unit.lessons.length;
        return SurfaceCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                AppIcon(AppIcons.lesson, size: AppSizes.iconSm, color: colors.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('الوحدة ${unit.unitId} · ${unit.titleAr} · الدرس ${lesson.number} من $total',
                      style: type.caption.copyWith(fontSize: 14)),
                ),
              ]),
              const SizedBox(height: AppSpacing.sm),
              Text(lesson.titleAr, style: type.headline),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(lesson.titleEn, style: type.termEn, textAlign: TextAlign.right),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: AppRadius.chip,
                    child: LinearProgressIndicator(value: done / total, minHeight: AppSizes.progressBar),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Directionality(textDirection: TextDirection.ltr, child: Text('$done/$total', style: type.label)),
              ]),
              const SizedBox(height: AppSpacing.lg),
              _PrimaryButton(
                label: rules.progress.completedLessons.isEmpty ? 'ابدأ درسك' : 'كمّل درسك',
                onPressed: () => openLesson(context, ref, lesson),
              ),
            ],
          ),
        );
      case UnitTestStep(:final unit):
        return SurfaceCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('خلّصت دروس الوحدة ${unit.unitId}!', style: type.headline),
              const SizedBox(height: AppSpacing.xs),
              Text('باقي اختبار الوحدة: 8 أسئلة، وتنجح من 6. لو نجحت تنفتح الوحدة اللي بعدها.', style: type.body),
              const SizedBox(height: AppSpacing.lg),
              _PrimaryButton(label: 'ابدأ اختبار الوحدة', onPressed: () => openUnitTest(context, ref, unit.unitId)),
            ],
          ),
        );
      case AllDoneStep():
        return SurfaceCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text('خلّصت كل الوحدات! فخورين فيك.', style: type.headline),
        );
    }
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label),
            const SizedBox(width: AppSpacing.sm),
            const Icon(Icons.arrow_forward),
          ],
        ),
      );
}

/// «مراجعة اليوم»: الدروس المستحقة في المراجعة المتباعدة، و«خرائطي».
class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.progress, required this.now});

  final Progress progress;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final colors = context.colors;
    final scheme = Theme.of(context).colorScheme;
    final due = SpacedReview.dueLessons(progress, now).length;
    final count = due > SpacedReview.maxLessonsPerSession ? SpacedReview.maxLessonsPerSession : due;
    final maps = TextButton.icon(
      onPressed: () => openMaps(context),
      icon: const AppIcon(AppIcons.map, size: AppSizes.iconSm),
      label: const Text('خرائطي'),
    );
    if (due == 0) {
      return SurfaceCard(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm),
        child: Row(children: [
          AppIcon(AppIcons.correct, size: AppSizes.iconSm, color: scheme.primary),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: Text('ما عندك مراجعة اليوم', style: type.body)),
          maps,
        ]),
      );
    }
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.hintContainer,
        borderRadius: AppRadius.card,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('مراجعة اليوم', style: type.title),
              const SizedBox(height: 2),
              Text(
                '$count ${count == 1 ? 'درس' : (count == 2 ? 'درسين' : 'دروس')} يحتاج تذكير · حوالي 5 دقايق',
                style: type.body.copyWith(color: colors.onHintContainer),
              ),
            ]),
          ),
          const Character(CharacterKind.meyar, CharacterMood.thinking, size: AppSizes.characterSm),
        ]),
        const SizedBox(height: AppSpacing.md),
        Row(children: [
          Expanded(
            child: FilledButton(
              onPressed: () => openReview(context),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
              child: const Text('ابدأ المراجعة'),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          maps,
        ]),
      ]),
    );
  }
}
