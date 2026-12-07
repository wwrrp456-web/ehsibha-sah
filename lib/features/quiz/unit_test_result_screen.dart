import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/clarifications.dart';
import '../../content/content_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/clarification_card.dart';
import '../../core/widgets/common.dart';
import '../../progress/models/progress.dart';
import '../../progress/progress_controller.dart';
import '../../progress/progression_rules.dart';
import '../lesson/lesson_complete_screen.dart' show Confetti, ZeroRings;
import '../lesson/lesson_navigation.dart';
import 'unit_test_screen.dart';

/// نتيجة اختبار الوحدة (التصميم 05-quiz و05-quiz-fail).
/// النجاح بلون الإنجاز، والرسوب بألوان هادية مع نقاط الضعف من `lesson_id`.
class UnitTestResultScreen extends ConsumerStatefulWidget {
  const UnitTestResultScreen({super.key, required this.unitId, required this.answers, required this.record});

  final int unitId;
  final List<int?> answers;
  final UnitTestRecord record;

  @override
  ConsumerState<UnitTestResultScreen> createState() => _UnitTestResultScreenState();
}

class _UnitTestResultScreenState extends ConsumerState<UnitTestResultScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: AppMotion.celebrateBig);

  bool get _passed => ProgressionRules.isPassingScore(widget.record.lastScore, widget.record.total);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_passed && !_c.isAnimating && _c.value == 0) {
      HapticFeedback.mediumImpact();
      AppMotion.reduced(context) ? _c.value = 1 : _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider).value;
    final unit = content?.unit(widget.unitId);
    if (content == null || unit == null) return const Scaffold();
    final score = widget.record.lastScore;
    final total = widget.record.total;
    final need = ProgressionRules.passMark(total);
    final weak = ProgressionRules.weakLessons(unit, widget.answers);
    final nextUnit = content.unit(unit.unitId + 1);
    final type = context.type;
    final colors = context.colors;
    final scheme = Theme.of(context).colorScheme;

    final header = <Widget>[
      ScaleTransition(
        scale: _passed ? CurvedAnimation(parent: _c, curve: AppMotion.pop) : const AlwaysStoppedAnimation(1),
        child: Character(CharacterKind.saffour, _passed ? CharacterMood.celebrate : CharacterMood.encourage, size: 160),
      ),
      const SizedBox(height: AppSpacing.sm),
      Text('اختبار الوحدة ${unit.unitId}', style: type.title.copyWith(color: colors.textSecondary)),
      const SizedBox(height: AppSpacing.xs),
      Container(
        key: const ValueKey('quiz-score'),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: _passed ? colors.achievement : scheme.surfaceContainerHighest,
          borderRadius: AppRadius.card,
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Text('$score/$total',
              style: type.display.copyWith(fontSize: 56, color: _passed ? colors.onAchievement : scheme.onSurface)),
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      Text(_passed ? 'نجحت!' : (score >= need - 2 ? 'قرّبت!' : 'ولا يهمك!'),
          style: type.display.copyWith(fontSize: 40)),
      const SizedBox(height: AppSpacing.xxs),
      Text(
        _passed
            ? 'تحتاج $need من $total، وجبت $score. ${nextUnit != null ? 'أنت جاهز للي بعده.' : 'خلّصت آخر وحدة!'}'
            : 'تحتاج $need من $total عشان تنجح. راجع هالدروس وارجع جرّب، الأسئلة بتكون أسهل.',
        style: type.body.copyWith(color: colors.textSecondary, fontSize: 17),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: AppSpacing.lg),
    ];

    final cards = <Widget>[
      if (_passed && nextUnit != null)
        _InfoTile(
          icon: Icons.lock_open_outlined,
          title: 'انفتحت الوحدة ${nextUnit.unitId}',
          subtitle: '${nextUnit.titleAr} \u2066(${nextUnit.titleEn})\u2069',
        ),
      if (!_passed && weak.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: Text('نقاط الضعف', style: type.titleSmall),
        ),
      for (final id in weak) _WeakLesson(unit: unit, lessonId: id, answers: widget.answers, passed: _passed),
    ];

    return Scaffold(
      body: Stack(
        children: [
          if (_passed) const Positioned.fill(child: ZeroRings()),
          if (_passed && !AppMotion.reduced(context))
            Positioned.fill(child: IgnorePointer(child: Confetti(animation: _c))),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.screenPadding),
                    children: [
                      Column(children: header),
                      for (final c in cards) Padding(padding: const EdgeInsets.only(bottom: AppSpacing.sm), child: c),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, 0, AppSpacing.screenPadding, AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_passed)
                        FilledButton(
                          onPressed: () => backToMap(context, ref, nextUnit?.unitId ?? unit.unitId),
                          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
                          child: Text(nextUnit != null ? 'يلا للوحدة ${nextUnit.unitId}' : 'ارجع للخريطة'),
                        )
                      else ...[
                        FilledButton(
                          onPressed: weak.isEmpty
                              ? null
                              : () => openLesson(context, ref, content.lesson(weak.first)!, replace: true),
                          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
                          child: const Text('ابدأ المراجعة'),
                        ),
                        TextButton(
                          onPressed: () => openUnitTest(context, ref, unit.unitId, replace: true),
                          child: const Text('عيد الاختبار'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.title, required this.subtitle});

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SurfaceCard(
      child: Row(children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: AppRadius.button),
          child: Center(child: Icon(icon, color: scheme.primary)),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: context.type.titleSmall),
            Text(subtitle, style: context.type.caption),
          ]),
        ),
      ]),
    );
  }
}

/// درس ضعيف: عدد الأسئلة اللي غلط فيها، زر «راجع»، وتوضيحات معيار لهالأسئلة.
class _WeakLesson extends ConsumerWidget {
  const _WeakLesson({required this.unit, required this.lessonId, required this.answers, required this.passed});

  final Unit unit;
  final String lessonId;
  final List<int?> answers;
  final bool passed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lesson = ref.watch(contentProvider).value!.lesson(lessonId)!;
    final wrongIdx = [
      for (var i = 0; i < unit.unitTest.length; i++)
        if (unit.unitTest[i].lessonId == lessonId && (i >= answers.length || answers[i] == null || !unit.unitTest[i].isCorrect(answers[i]!)))
          i,
    ];
    final n = wrongIdx.length;
    final wrongText = n == 1 ? 'سؤال واحد غلط' : (n == 2 ? 'سؤالين غلط' : '$n أسئلة غلط');
    final scheme = Theme.of(context).colorScheme;
    final colors = context.colors;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: passed ? scheme.primaryContainer : colors.wrongContainer,
                borderRadius: AppRadius.button,
              ),
              child: Center(child: Icon(Icons.track_changes, color: passed ? scheme.primary : colors.wrong)),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(passed ? 'راجع: ${lesson.titleAr}' : lesson.titleAr, style: context.type.titleSmall),
                Text('\u2066(${lesson.titleEn})\u2069 · $wrongText', style: context.type.caption),
              ]),
            ),
            FilledButton.tonal(
              onPressed: () => openLesson(context, ref, lesson),
              style: FilledButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeightSmall)),
              child: const Text('راجع'),
            ),
          ]),
          for (final i in wrongIdx)
            ClarificationsAt(lessonId: lessonId, anchors: const [ClarificationAnchor.unitTest], index: i),
        ],
      ),
    );
  }
}
