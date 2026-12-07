import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/character.dart';
import '../../platform/sound_service.dart';
import '../../progress/progress_controller.dart';
import '../quiz/unit_test_screen.dart';
import '../life/lesson_map_card.dart';
import 'lesson_navigation.dart';

/// لحظة إكمال الدرس: كونفيتي رموز رياضية، حلقات الصفر، وصفّور يحتفل.
/// الاحتفال ما يمنع المتعلّم: «كمّل» يشتغل فوراً.
class LessonCompleteScreen extends ConsumerStatefulWidget {
  const LessonCompleteScreen({super.key, required this.lessonId, required this.firstTryCorrect, required this.total});

  final String lessonId;
  final int firstTryCorrect;
  final int total;

  @override
  ConsumerState<LessonCompleteScreen> createState() => _LessonCompleteScreenState();
}

class _LessonCompleteScreenState extends ConsumerState<LessonCompleteScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: AppMotion.celebrate);

  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
    ref.read(soundServiceProvider).play(SoundEffect.complete);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_c.isAnimating && _c.value == 0) {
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
    final rules = ref.watch(rulesProvider);
    final lesson = rules?.content.lesson(widget.lessonId);
    if (rules == null || lesson == null) return const Scaffold();
    final unit = rules.content.unit(lesson.unitId)!;
    final streak = rules.progress.streak.current;
    final next = rules.currentLessonIn(unit);
    final testDue = next == null && rules.isUnitTestUnlocked(unit.unitId) && !rules.progress.isUnitTestPassed(unit.unitId);
    final type = context.type;
    final colors = context.colors;
    final reduced = AppMotion.reduced(context);

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: ZeroRings()),
          if (!reduced) Positioned.fill(child: IgnorePointer(child: Confetti(animation: _c))),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            ScaleTransition(
                              scale: CurvedAnimation(parent: _c, curve: AppMotion.pop),
                              child: const Character(CharacterKind.saffour, CharacterMood.celebrate,
                                  size: AppSizes.characterLg),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text('خلّصت الدرس!', style: type.display.copyWith(fontSize: 40)),
                            const SizedBox(height: AppSpacing.xs),
                            Text(lesson.titleAr, style: type.title, textAlign: TextAlign.center),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(lesson.titleEn, style: type.termEn),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Row(children: [
                              _Stat(value: '${widget.firstTryCorrect}/${widget.total}', label: 'صح من أول مرة'),
                              const SizedBox(width: AppSpacing.sm),
                              _Stat(value: '${rules.completedCountIn(unit)}/${unit.lessons.length}', label: 'الوحدة ${unit.unitId}'),
                              const SizedBox(width: AppSpacing.sm),
                              _Stat(
                                value: '$streak',
                                label: 'أيام سلسلة',
                                icon: AppIcon(AppIcons.streak, size: 22, color: colors.achievement),
                                valueColor: colors.onAchievementContainer,
                              ),
                            ]),
                            const SizedBox(height: AppSpacing.lg),
                            LessonMapCardView(lessonId: lesson.id),
                            if (ref.watch(lifeProvider).value?.lesson(lesson.id) != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Text('محفوظة في «خرائطي»، والدرس بيرجع لك في المراجعة عشان ما يطير.',
                                  style: type.caption.copyWith(fontSize: 14), textAlign: TextAlign.center),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton(
                    onPressed: () {
                      if (next != null) {
                        openLesson(context, ref, next, replace: true);
                      } else if (testDue) {
                        openUnitTest(context, ref, unit.unitId, replace: true);
                      } else {
                        backToMap(context, ref, unit.unitId);
                      }
                    },
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
                    child: Text(next != null ? 'كمّل للدرس الجاي' : (testDue ? 'يلا لاختبار الوحدة' : 'كمّل')),
                  ),
                  TextButton(
                    onPressed: () => backToMap(context, ref, unit.unitId),
                    child: const Text('ارجع للخريطة'),
                  ),

                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.icon, this.valueColor});

  final String value;
  final String label;
  final Widget? icon;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.xs),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: AppRadius.card,
            boxShadow: AppShadows.card(context.colors.shadow),
          ),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(value, style: context.type.title.copyWith(fontWeight: FontWeight.w700, color: valueColor)),
              ),
              if (icon != null) ...[const SizedBox(width: 4), icon!],
            ]),
            const SizedBox(height: 2),
            Text(label, style: context.type.caption.copyWith(fontSize: 13), textAlign: TextAlign.center),
          ]),
        ),
      );
}

/// نمط «حلقات الصفر»: محجوز للإنجاز فقط.
class ZeroRings extends StatelessWidget {
  const ZeroRings({super.key});

  @override
  Widget build(BuildContext context) {
    final opacity = Theme.of(context).brightness == Brightness.dark ? 0.16 : 0.14;
    return Opacity(
      opacity: opacity,
      child: LayoutBuilder(builder: (context, c) {
        const tile = 240.0;
        return ClipRect(
          child: Wrap(
            children: [
              for (var i = 0; i < ((c.maxWidth / tile).ceil() * (c.maxHeight / tile).ceil()); i++)
                SvgPicture.asset('assets/patterns/zero-rings.svg', width: tile, height: tile),
            ],
          ),
        );
      }),
    );
  }
}

/// كونفيتي من رموز رياضية (+ × ÷ = ✓ ○) بألوان الإنجاز والفيروزي، تطلع وتنزل بجاذبية.
class Confetti extends StatelessWidget {
  const Confetti({super.key, required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return CustomPaint(
      painter: _ConfettiPainter(animation, [c.achievement, c.accent, AppTokens.brandMint, c.achievement]),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.animation, this.palette) : super(repaint: animation);

  final Animation<double> animation;
  final List<Color> palette;
  static const _symbols = ['+', '×', '÷', '=', '✓', '○'];
  static final _pieces = List.generate(28, (i) {
    final r = math.Random(i * 7919);
    return (r.nextDouble(), r.nextDouble() * 0.6 + 0.5, (r.nextDouble() - 0.5) * 0.4, r.nextDouble() * 6);
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t == 0 || t == 1) return;
    for (var i = 0; i < _pieces.length; i++) {
      final (x0, v, drift, spin) = _pieces[i];
      // قذف للأعلى ثم جاذبية
      final y = size.height * (1 - v * 1.6 * t + 1.2 * t * t);
      final x = size.width * (x0 + drift * t);
      final tp = TextPainter(
        text: TextSpan(
          text: _symbols[i % _symbols.length],
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: palette[i % palette.length].withValues(alpha: 1 - t * 0.6)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(spin * t);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
