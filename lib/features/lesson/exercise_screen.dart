import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/content_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/math_text.dart';
import '../../progress/progress_controller.dart';
import '../../progress/progression_rules.dart';
import '../../content/clarifications.dart';
import '../../core/widgets/clarification_card.dart';
import '../assistant/assistant_launcher.dart';
import '../../platform/sound_service.dart';
import '../reports/report_sheet.dart';
import 'lesson_complete_screen.dart';

/// التمارين: الضغط على الخيار يتحقق فوراً. خطأ أول ← تلميح معيار، خطأ ثاني ←
/// الجواب الصحيح بالفيروزي. الدرس يكتمل لما تنحل كل التمارين صح (ولو بعد
/// محاولات)، فالتمرين اللي انكشف جوابه يرجع في آخر الدور مرة ثانية.
class ExerciseScreen extends ConsumerStatefulWidget {
  const ExerciseScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  ConsumerState<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends ConsumerState<ExerciseScreen> {
  /// ترتيب التمارين الباقية (أرقامها في الدرس).
  late List<int> _queue;
  final Set<int> _solved = {};
  final Set<int> _retried = {};
  int _firstTryCorrect = 0;

  List<int> _picks = [];
  int? _shake;
  bool _initialized = false;

  void _init(Lesson lesson) {
    if (_initialized) return;
    _queue = [for (var i = 0; i < lesson.exercises.length; i++) i];
    _initialized = true;
  }

  int get _current => _queue.first;

  Future<void> _pick(Lesson lesson, int choice) async {
    final ex = lesson.exercises[_current];
    if (_picks.contains(choice) || _isSolved(ex) || _isRevealed(ex)) return;
    setState(() {
      _picks = [..._picks, choice];
      _shake = ex.isCorrect(choice) ? null : choice;
    });
    if (ex.isCorrect(choice)) {
      HapticFeedback.lightImpact();
      ref.read(soundServiceProvider).play(SoundEffect.correct);
      ref.read(progressProvider.notifier).recordExerciseCorrect();
      if (_picks.length == 1 && !_retried.contains(_current)) _firstTryCorrect++;
    } else {
      await ref.read(progressProvider.notifier).recordExerciseMistake(lesson.id);
    }
  }

  bool _isSolved(Exercise ex) => _picks.any(ex.isCorrect);
  int _wrongCount(Exercise ex) => _picks.where((p) => !ex.isCorrect(p)).length;
  bool _isRevealed(Exercise ex) =>
      !_isSolved(ex) && ProgressionRules.feedbackAfterWrong(_wrongCount(ex)) == ExerciseFeedback.revealAnswer;

  Future<void> _next(Lesson lesson) async {
    final ex = lesson.exercises[_current];
    final done = _queue.removeAt(0);
    if (_isSolved(ex)) {
      _solved.add(done);
    } else {
      _queue.add(done); // يرجع في الآخر
      _retried.add(done);
    }
    if (_queue.isEmpty) {
      await ref.read(progressProvider.notifier).completeLesson(lesson.id);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => LessonCompleteScreen(
          lessonId: lesson.id,
          firstTryCorrect: _firstTryCorrect,
          total: lesson.exercises.length,
        ),
      ));
      return;
    }
    setState(() {
      _picks = [];
      _shake = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lesson = ref.watch(contentProvider).value?.lesson(widget.lessonId);
    if (lesson == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    _init(lesson);
    final scale = ref.watch(settingsProvider.select((s) => s.lessonTextScale));
    final type = context.lessonType(scale);
    final ex = lesson.exercises[_current];
    final solved = _isSolved(ex);
    final revealed = _isRevealed(ex);
    final wrongs = _wrongCount(ex);
    final isLastInQueue = _queue.length == 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _ExerciseTopBar(
              total: lesson.exercises.length,
              solved: _solved.length + (solved ? 1 : 0),
              position: _solved.length + 1,
              lessonId: lesson.id,
              questionIndex: _current,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                children: [
                  if (_retried.contains(_current) && _picks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text('رجعنا لهذا التمرين. جرّبه مرة ثانية، صرت تعرف الطريقة.',
                          style: context.type.body.copyWith(color: context.colors.textSecondary)),
                    ),
                  SurfaceCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(children: [
                      InfoChip(label: lesson.titleAr),
                      const SizedBox(height: AppSpacing.md),
                      MathText(ex.q, style: type.title.copyWith(fontSize: (type.title.fontSize ?? 20) * 1.1),
                          textAlign: TextAlign.center),
                    ]),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _Choices(
                    exercise: ex,
                    picks: _picks,
                    revealed: revealed,
                    shake: _shake,
                    type: type,
                    onPick: (i) => _pick(lesson, i),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (!solved && wrongs == 1) ...[
                    _HintCard(hint: ex.hint, type: type),
                    ClarificationsAt(
                      lessonId: lesson.id,
                      anchors: const [ClarificationAnchor.exercise],
                      index: _current,
                      textScale: type.lessonBody.fontSize! / 18,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      onPressed: () => openAssistant(
                        context,
                        ref,
                        lessonId: lesson.id,
                        exerciseIndex: _current,
                        userAnswer: ex.choices[_picks.lastWhere((p) => !ex.isCorrect(p))],
                        autoHint: true,
                      ),
                      icon: const AppIcon(AppIcons.assistant, size: AppSizes.iconSm),
                      label: const Text('اسأل معيار خطوة بخطوة'),
                    ),
                  ],
                  if (revealed) ...[
                    _RevealCard(exercise: ex, type: type),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(
                      onPressed: () => _next(lesson),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
                      child: const Text('التالي'),
                    ),
                  ],
                ],
              ),
            ),
            if (solved)
              _WinPanel(
                firstTry: _picks.length == 1,
                buttonLabel: isLastInQueue ? 'خلّص الدرس' : 'التالي',
                onNext: () => _next(lesson),
              ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseTopBar extends StatelessWidget {
  const _ExerciseTopBar({
    required this.total,
    required this.solved,
    required this.position,
    required this.lessonId,
    required this.questionIndex,
  });

  final String lessonId;
  final int questionIndex;

  final int total;
  final int solved;
  final int position;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xxs),
      child: Row(
        children: [
          IconButton(
            tooltip: 'بلّغ عن خطأ',
            onPressed: () => openReportSheet(context, lessonId: lessonId, questionIndex: questionIndex),
            icon: const AppIcon(AppIcons.report, size: AppSizes.iconSm),
          ),
          Text('التمرين ${math.min(position, total)} من $total',
              style: context.type.label.copyWith(color: context.colors.textSecondary)),
          const SizedBox(width: AppSpacing.sm),
          for (var i = 0; i < total; i++)
            Container(
              width: 36,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                borderRadius: AppRadius.chip,
                color: i < solved
                    ? scheme.primary
                    : i == solved
                        ? scheme.primary.withValues(alpha: 0.35)
                        : scheme.surfaceContainerHighest,
              ),
            ),
          const Spacer(),
          IconButton(tooltip: 'إغلاق', onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.close)),
        ],
      ),
    );
  }
}

enum _ChoiceState { normal, correct, wrong, reveal, off }

class _Choices extends StatelessWidget {
  const _Choices({
    required this.exercise,
    required this.picks,
    required this.revealed,
    required this.shake,
    required this.type,
    required this.onPick,
  });

  final Exercise exercise;
  final List<int> picks;
  final bool revealed;
  final int? shake;
  final AppTypography type;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final solved = picks.any(exercise.isCorrect);
    _ChoiceState stateOf(int i) {
      if (picks.contains(i)) return exercise.isCorrect(i) ? _ChoiceState.correct : _ChoiceState.wrong;
      if (revealed && exercise.isCorrect(i)) return _ChoiceState.reveal;
      if (solved || revealed) return _ChoiceState.off;
      return _ChoiceState.normal;
    }

    return LayoutBuilder(builder: (context, c) {
      // خيارات قصيرة ← عمودين، طويلة ← عمود واحد.
      final long = exercise.choices.any((s) => s.length > 14);
      final w = long ? c.maxWidth : (c.maxWidth - AppSpacing.sm) / 2;
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (var i = 0; i < exercise.choices.length; i++)
            SizedBox(
              width: w,
              child: _ShakeOnce(
                key: ValueKey('shake-$i-${shake == i ? picks.length : 0}'),
                active: shake == i,
                child: _ChoiceTile(
                  key: ValueKey('choice-$i'),
                  text: exercise.choices[i],
                  state: stateOf(i),
                  type: type,
                  onTap: () => onPick(i),
                ),
              ),
            ),
        ],
      );
    });
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({super.key, required this.text, required this.state, required this.type, required this.onTap});

  final String text;
  final _ChoiceState state;
  final AppTypography type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = context.colors;
    final (bg, border, fg, width, mark) = switch (state) {
      _ChoiceState.normal => (scheme.surface, c.palette.outline, scheme.onSurface, AppBorders.normal, null),
      _ChoiceState.correct => (c.achievementContainer, c.achievementStrong, c.onAchievementContainer, AppBorders.selected, AppIcons.correct),
      _ChoiceState.wrong => (c.wrongContainer, c.wrong, c.onWrongContainer, AppBorders.focus, AppIcons.wrong),
      _ChoiceState.reveal => (scheme.surface, scheme.primary, scheme.primary, AppBorders.selected, AppIcons.correct),
      _ChoiceState.off => (scheme.surface, c.palette.outline, c.textDisabled, AppBorders.hairline, null),
    };
    final markColor = switch (state) {
      _ChoiceState.correct => c.achievementStrong,
      _ChoiceState.wrong => c.wrong,
      _ => scheme.primary,
    };
    final enabled = state == _ChoiceState.normal;
    final label = switch (state) {
      _ChoiceState.correct => '، صح',
      _ChoiceState.wrong => '، خطأ',
      _ChoiceState.reveal => '، الجواب الصحيح',
      _ => '',
    };

    return Semantics(
      button: true,
      enabled: enabled,
      label: '$text$label',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.quick),
        constraints: const BoxConstraints(minHeight: 72),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadius.choice,
          border: Border.all(color: border, width: width),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: AppRadius.choice,
            onTap: enabled ? onTap : null,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                  child: Center(
                    child: MathText(text,
                        style: type.title.copyWith(color: fg, fontSize: (type.title.fontSize ?? 20) * 0.95),
                        textAlign: TextAlign.center),
                  ),
                ),
                if (mark != null)
                  PositionedDirectional(
                    top: AppSpacing.xs,
                    start: AppSpacing.xs,
                    child: AppIcon(mark, size: AppSizes.iconSm, color: markColor),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// هزّة أفقية ±6dp ثلاث مرات متناقصة عند الخطأ (بدون اهتزاز للجوال).
class _ShakeOnce extends StatefulWidget {
  const _ShakeOnce({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_ShakeOnce> createState() => _ShakeOnceState();
}

class _ShakeOnceState extends State<_ShakeOnce> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: AppMotion.emphasized);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.active && !AppMotion.reduced(context) && !_c.isAnimating && _c.value == 0) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = _c.value;
          final dx = math.sin(t * math.pi * 6) * 6 * (1 - t);
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: widget.child,
      );
}

class _HintCard extends StatelessWidget {
  const _HintCard({required this.hint, required this.type});

  final String hint;
  final AppTypography type;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: c.hintContainer, borderRadius: AppRadius.card),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('تلميح من معيار', style: context.type.titleSmall.copyWith(color: scheme.primary)),
                const SizedBox(height: AppSpacing.xxs),
                MathText(hint, style: type.lessonBody.copyWith(color: c.onHintContainer, fontSize: 16 * (type.lessonBody.fontSize! / 18))),
                const SizedBox(height: AppSpacing.xxs),
                Text('جرّب مرة ثانية، تقدر!', style: context.type.caption.copyWith(fontSize: 14)),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const Character(CharacterKind.meyar, CharacterMood.encourage, size: AppSizes.characterSm),
        ],
      ),
    );
  }
}

class _RevealCard extends StatelessWidget {
  const _RevealCard({required this.exercise, required this.type});

  final Exercise exercise;
  final AppTypography type;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            AppIcon(AppIcons.correct, color: scheme.primary),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: MathText('الجواب الصحيح: ${exercise.correctChoice}',
                  style: context.type.titleSmall.copyWith(color: scheme.primary)),
            ),
          ]),
          const SizedBox(height: AppSpacing.xs),
          MathText(exercise.hint, style: context.type.body.copyWith(color: context.colors.textSecondary)),
          const SizedBox(height: AppSpacing.xs),
          Text('بنرجع لهذا التمرين في الآخر عشان تحلّه بنفسك.', style: context.type.caption.copyWith(fontSize: 14)),
        ],
      ),
    );
  }
}

/// «صح عليك!» من صفّور، بخلفية الإنجاز.
class _WinPanel extends StatelessWidget {
  const _WinPanel({required this.firstTry, required this.buttonLabel, required this.onNext});

  final bool firstTry;
  final String buttonLabel;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.of(context, AppMotion.emphasized),
      curve: AppMotion.easeDecelerate,
      builder: (context, t, child) => FractionalTranslation(translation: Offset(0, 1 - t), child: child),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, AppSpacing.lg, AppSpacing.screenPadding, AppSpacing.md),
        decoration: BoxDecoration(
          color: c.achievementContainer,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('صح عليك!', style: context.type.headline.copyWith(fontSize: 28)),
                    Text(firstTry ? 'من أول محاولة. كمّل كذا.' : 'وصلت لها. هذا هو التعلّم.',
                        style: context.type.body.copyWith(color: c.onAchievementContainer)),
                  ],
                ),
              ),
              const Character(CharacterKind.saffour, CharacterMood.celebrate, size: 84),
            ]),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: onNext,
              style: FilledButton.styleFrom(
                backgroundColor: c.achievement,
                foregroundColor: c.onAchievement,
                minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
              ),
              child: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}
