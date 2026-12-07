import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/clarifications.dart';
import '../../content/content_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/math_text.dart';
import '../../progress/progress_controller.dart';
import '../assistant/assistant_launcher.dart';
import '../interactive/interactive_factory.dart';
import '../reports/report_sheet.dart';
import 'exercise_screen.dart';
import '../../core/widgets/clarification_card.dart';

/// شاشة الدرس: بطاقات بترتيب دليل المحتوى (7، أو 6 بدون رسم تفاعلي).
/// السحب يمين = التالي، وأزرار السابق/التالي دايم موجودة.
class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  final _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int i, int count) {
    if (i < 0 || i >= count) return;
    _pages.animateToPage(i, duration: AppMotion.of(context, AppMotion.storySwipe), curve: AppMotion.easeStandard);
  }

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider).value;
    final lesson = content?.lesson(widget.lessonId);
    if (lesson == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final scale = ref.watch(settingsProvider.select((s) => s.lessonTextScale));
    final type = context.lessonType(scale);
    final cards = lesson.cards;
    final isLast = _index == cards.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _StoryProgress(count: cards.length, index: _index),
            _LessonTopBar(lessonId: lesson.id, title: lesson.titleAr, subtitle: 'الوحدة ${lesson.unitId} · الدرس ${lesson.number}'),
            Expanded(
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _pages,
                    itemCount: cards.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.md),
                      child: _LessonCardView(
                        lesson: lesson,
                        card: cards[i],
                        position: i + 1,
                        total: cards.length,
                        type: type,
                      ),
                    ),
                  ),
                  if (!isLast)
                    PositionedDirectional(
                      end: AppSpacing.md,
                      bottom: AppSpacing.xs,
                      child: _MeyarFab(showTip: _index == 0, lessonId: lesson.id),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _index == 0 ? null : () => _go(_index - 1, cards.length),
                      child: const Text('السابق'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: isLast ? null : () => _go(_index + 1, cards.length),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [Text('التالي'), SizedBox(width: AppSpacing.xs), Icon(Icons.arrow_forward, size: 20)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Text('اسحب البطاقة يمين للتالي', style: context.type.caption),
            ),
          ],
        ),
      ),
    );
  }
}

/// شرائط أعلى الشاشة تمتلئ من اليمين.
class _StoryProgress extends StatelessWidget {
  const _StoryProgress({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, AppSpacing.sm, AppSpacing.screenPadding, 0),
      child: Row(
        children: [
          for (var i = 0; i < count; i++)
            Expanded(
              child: AnimatedContainer(
                duration: AppMotion.of(context, AppMotion.emphasized),
                height: 5,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: i <= index ? scheme.primary : scheme.surfaceContainerHighest,
                  borderRadius: AppRadius.chip,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LessonTopBar extends StatelessWidget {
  const _LessonTopBar({required this.lessonId, required this.title, required this.subtitle});

  final String lessonId;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xxs),
      child: Row(
        children: [
          IconButton(
            tooltip: 'بلّغ عن خطأ',
            onPressed: () => openReportSheet(context, lessonId: lessonId),
            icon: const AppIcon(AppIcons.report),
          ),
          Expanded(
            child: Column(
              children: [
                Text(title, style: type.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(subtitle, style: type.caption),
              ],
            ),
          ),
          IconButton(tooltip: 'إغلاق', onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.close)),
        ],
      ),
    );
  }
}

class _MeyarFab extends ConsumerWidget {
  const _MeyarFab({required this.showTip, required this.lessonId});

  final bool showTip;
  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTip)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
            decoration: BoxDecoration(color: scheme.inverseSurface, borderRadius: AppRadius.input),
            child: Text('محتاج مساعدة؟', style: context.type.label.copyWith(color: scheme.onInverseSurface)),
          ),
        Semantics(
          button: true,
          label: 'اسأل معيار',
          child: GestureDetector(
            onTap: () => openAssistant(context, ref, lessonId: lessonId),
            child: const Character(CharacterKind.meyar, CharacterMood.welcome, size: AppSizes.characterSm),
          ),
        ),
      ],
    );
  }
}

class _LessonCardView extends StatelessWidget {
  const _LessonCardView({
    required this.lesson,
    required this.card,
    required this.position,
    required this.total,
    required this.type,
  });

  final Lesson lesson;
  final LessonCard card;
  final int position;
  final int total;
  final AppTypography type;

  static const _kinds = {
    LessonCard.realLife: ('من الحياة', AppIcons.lesson),
    LessonCard.explanation: ('الشرح', AppIcons.hint),
    LessonCard.interactive: ('جرّب بنفسك', AppIcons.practice),
    LessonCard.steps: ('الخطوات', AppIcons.report),
    LessonCard.workedExample: ('مثال محلول', AppIcons.correct),
    LessonCard.whereUsed: ('وين تستخدمها', AppIcons.map),
    LessonCard.exercises: ('التمارين', AppIcons.practice),
  };

  @override
  Widget build(BuildContext context) {
    final (label, icon) = _kinds[card]!;
    final body = switch (card) {
      LessonCard.realLife => _textBody(lesson.realLife, top: const _CardCharacter(CharacterMood.thinking)),
      LessonCard.explanation => _ExplanationBody(lesson: lesson, type: type),
      LessonCard.interactive => lesson.interactive == null
          ? _InteractivePlaceholder(type: type)
          : buildInteractive(lesson.interactive!, lessonId: lesson.id, textScale: type.lessonBody.fontSize! / 18),
      LessonCard.steps => _StepsBody(lessonId: lesson.id, steps: lesson.steps, type: type),
      LessonCard.workedExample => _WorkedExampleBody(lessonId: lesson.id, example: lesson.workedExample, type: type),
      LessonCard.whereUsed => _WhereUsedBody(text: lesson.whereUsed, type: type),
      LessonCard.exercises => _GoBody(lesson: lesson),
    };

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            InfoChip(label: label, icon: icon),
            const SizedBox(width: AppSpacing.xs),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text('$position/$total', style: context.type.label.copyWith(color: context.colors.textSecondary)),
            ),
          ]),
          const SizedBox(height: AppSpacing.md),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget _textBody(String text, {Widget? top}) => SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 72),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (top != null) ...[top, const SizedBox(height: AppSpacing.md)],
            MathText(text, style: type.lessonBody),
          ],
        ),
      );
}

class _CardCharacter extends StatelessWidget {
  const _CardCharacter(this.mood);

  final CharacterMood mood;

  @override
  Widget build(BuildContext context) => Container(
        height: 150,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
        ),
        child: Center(child: Character(CharacterKind.saffour, mood, size: 120)),
      );
}

class _ExplanationBody extends StatelessWidget {
  const _ExplanationBody({required this.lesson, required this.type});

  final Lesson lesson;
  final AppTypography type;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MathText(lesson.explanation, style: type.lessonBody),
          const SizedBox(height: AppSpacing.lg),
          Text('المصطلحات', style: context.type.titleSmall.copyWith(color: context.colors.textSecondary)),
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(builder: (context, c) {
            final w = (c.maxWidth - AppSpacing.sm) / 2;
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final t in lesson.terms)
                  Container(
                    width: w,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.ar, style: context.type.titleSmall.copyWith(color: scheme.onPrimaryContainer)),
                        // المصطلح الإنجليزي LTR بين قوسين (الدستور III).
                        Text('\u2066(${t.en})\u2069', style: context.type.termEn),
                      ],
                    ),
                  ),
              ],
            );
          }),
          ClarificationsAt(
            lessonId: lesson.id,
            anchors: const [ClarificationAnchor.explanation, ClarificationAnchor.terms],
            textScale: type.lessonBody.fontSize! / 18,
            padding: const EdgeInsets.only(top: AppSpacing.md),
          ),
        ],
      ),
    );
  }
}

class _InteractivePlaceholder extends StatelessWidget {
  const _InteractivePlaceholder({required this.type});

  final AppTypography type;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Character(CharacterKind.meyar, CharacterMood.thinking, size: AppSizes.characterMd),
            const SizedBox(height: AppSpacing.md),
            Text('هنا بيكون رسم تفاعلي تجرّب فيه بيدك.', style: type.lessonBody, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.xs),
            Text('نجهّزه في التحديث الجاي. كمّل للبطاقة التالية.',
                style: context.type.body.copyWith(color: context.colors.textSecondary), textAlign: TextAlign.center),
          ],
        ),
      );
}

class _StepsBody extends StatelessWidget {
  const _StepsBody({required this.lessonId, required this.steps, required this.type});

  final String lessonId;
  final List<String> steps;
  final AppTypography type;

  @override
  Widget build(BuildContext context) => ListView.separated(
        padding: const EdgeInsets.only(bottom: 72),
        itemCount: steps.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, i) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _NumberBadge(i + 1),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: MathText(steps[i], style: type.lessonBody)),
              ],
            ),
            ClarificationsAt(
              lessonId: lessonId,
              anchors: const [ClarificationAnchor.steps],
              index: i,
              textScale: type.lessonBody.fontSize! / 18,
            ),
          ],
        ),
      );
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge(this.n);

  final int n;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 30,
      height: 30,
      margin: const EdgeInsets.only(top: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: context.colors.accent),
      child: Text('$n', style: context.type.label.copyWith(color: scheme.onPrimary, fontWeight: FontWeight.w700)),
    );
  }
}

/// المثال المحلول خطوة خطوة بزر «الخطوة التالية».
class _WorkedExampleBody extends StatefulWidget {
  const _WorkedExampleBody({required this.lessonId, required this.example, required this.type});

  final String lessonId;
  final WorkedExample example;
  final AppTypography type;

  @override
  State<_WorkedExampleBody> createState() => _WorkedExampleBodyState();
}

class _WorkedExampleBodyState extends State<_WorkedExampleBody> {
  int _shown = 1;

  @override
  Widget build(BuildContext context) {
    final ex = widget.example;
    final type = widget.type;
    final scheme = Theme.of(context).colorScheme;
    final all = _shown >= ex.solutionSteps.length;
    final dotsColor = scheme.onSurface.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.12 : 0.10);

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: context.colors.palette.outline, width: AppBorders.normal),
                borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
              ),
              child: Stack(
                children: [
                  // نمط «نقاط» خلف المثال المحلول (قاعدة الأنماط في الهوية).
                  Positioned.fill(child: _DotsPattern(color: dotsColor)),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        MathText(ex.problem, style: type.title, textAlign: TextAlign.center),
                        for (var i = 0; i < ex.solutionSteps.length && i < _shown; i++) ...[
                          const Divider(height: AppSpacing.lg),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _NumberBadge(i + 1),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(child: MathText(ex.solutionSteps[i], style: type.lessonBody)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (var i = 0; i < ex.solutionSteps.length && i < _shown; i++)
            ClarificationsAt(
              lessonId: widget.lessonId,
              anchors: const [ClarificationAnchor.workedExample],
              index: i,
              textScale: type.lessonBody.fontSize! / 18,
            ),
          const SizedBox(height: AppSpacing.md),
          if (all)
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: AppRadius.button),
              child: Row(children: [
                AppIcon(AppIcons.correct, color: scheme.primary),
                const SizedBox(width: AppSpacing.xs),
                Expanded(child: MathText('الجواب: ${ex.answer}', style: type.lessonBody.copyWith(fontWeight: FontWeight.w600))),
              ]),
            )
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.tonal(
                onPressed: () => setState(() => _shown++),
                style: FilledButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeightSmall)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('الخطوة التالية'),
                  SizedBox(width: AppSpacing.xs),
                  Icon(Icons.chevron_left, size: 20),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

class _DotsPattern extends StatelessWidget {
  const _DotsPattern({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _DotsPainter(color));
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    for (var y = 10.0; y < size.height; y += 20) {
      for (var x = 10.0; x < size.width; x += 20) {
        canvas.drawCircle(Offset(x, y), 1.4, p);
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.color != color;
}

class _WhereUsedBody extends StatelessWidget {
  const _WhereUsedBody({required this.text, required this.type});

  final String text;
  final AppTypography type;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 72),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MathText(text, style: type.lessonBody),
            const SizedBox(height: AppSpacing.xl),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Character(CharacterKind.saffour, CharacterMood.encourage, size: 96),
                SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.lg),
                    child: SpeechBubble(child: Text('باقي خطوة: التمارين!')),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

/// البطاقة الأخيرة: «جاهز تتمرّن؟».
class _GoBody extends StatelessWidget {
  const _GoBody({required this.lesson});

  final Lesson lesson;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const Character(CharacterKind.saffour, CharacterMood.welcome, size: 150),
                    const SizedBox(height: AppSpacing.sm),
                    Text('جاهز تتمرّن؟', style: context.type.headline),
                    const SizedBox(height: AppSpacing.xs),
                    Text('${lesson.exercises.length} تمارين قصيرة. لو غلطت، معيار يعطيك تلميح.',
                        style: context.type.body.copyWith(color: context.colors.textSecondary),
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => ExerciseScreen(lessonId: lesson.id)),
            ),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
            child: const Text('يلا نتمرّن'),
          ),
        ],
      );
}

