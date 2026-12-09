import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/tricks_content.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/math_text.dart';
import '../../platform/sound_service.dart';
import '../../progress/progress_controller.dart';
import '../lesson/lesson_complete_screen.dart' show Confetti, ZeroRings;
import '../life/question_flow.dart';
import 'times_grid.dart';

Future<void> openTrick(BuildContext context, String trickId, {bool replace = false}) {
  final route = MaterialPageRoute<void>(builder: (_) => TrickScreen(trickId: trickId));
  final nav = Navigator.of(context);
  return replace ? nav.pushReplacement(route) : nav.push(route);
}

/// حيلة وحدة: صفّور يقدّمها ← معيار يشرح ليش تشتغل ← المثال خطوة خطوة ← 3 أسئلة ← احتفال و«جدولك».
class TrickScreen extends ConsumerStatefulWidget {
  const TrickScreen({super.key, required this.trickId});

  final String trickId;

  @override
  ConsumerState<TrickScreen> createState() => _TrickScreenState();
}

class _TrickScreenState extends ConsumerState<TrickScreen> {
  /// -2 ← التقديم وليش، -1 ← المثال، 0..n-1 ← الأسئلة، n ← الإنجاز.
  int _step = -2;

  /// الخانات اللي كانت ملوّنة قبل هذي الحيلة (عشان نبيّن الجديد بالعنبري).
  Set<(int, int)>? _coveredBefore;
  bool _wasDone = false;

  Future<void> _finish(TricksLibrary lib, int n) async {
    final done = ref.read(progressProvider).tricksDone;
    _coveredBefore = lib.coveredBy(done.keys);
    _wasDone = done.containsKey(widget.trickId);
    await ref.read(progressProvider.notifier).completeTrick(widget.trickId);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    ref.read(soundServiceProvider).play(SoundEffect.complete);
    setState(() => _step = n);
  }

  @override
  Widget build(BuildContext context) {
    final lib = ref.watch(tricksProvider).value;
    final trick = lib?.trick(widget.trickId);
    if (lib == null || trick == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final scale = ref.watch(settingsProvider.select((s) => s.lessonTextScale));
    final type = context.lessonType(scale);
    final n = trick.questions.length;

    if (_step >= n) return _DoneView(lib: lib, trick: trick, coveredBefore: _coveredBefore ?? const {}, wasDone: _wasDone);

    final Widget body;
    if (_step == -2) {
      body = _IntroView(trick: trick, type: type, onNext: () => setState(() => _step = -1));
    } else if (_step == -1) {
      body = _ExampleView(trick: trick, type: type, onNext: () => setState(() => _step = 0));
    } else {
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('جرّب بنفسك: ${_step + 1} من $n', style: context.type.label.copyWith(color: context.colors.textSecondary)),
        const SizedBox(height: AppSpacing.xs),
        QuestionFlow(
          key: ValueKey('trick-${trick.id}-$_step'),
          question: trick.questions[_step],
          type: type,
          nextLabel: _step == n - 1 ? 'خلّصت!' : 'السؤال الجاي',
          onNext: (_) => _step == n - 1 ? _finish(lib, n) : setState(() => _step++),
        ),
      ]);
    }

    // شريط تقدّم: التقديم + المثال + الأسئلة.
    final progress = (_step + 3) / (n + 2);
    return Scaffold(
      appBar: AppBar(
        title: MathText(trick.title, style: context.type.titleSmall, maxLines: 1),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(AppSizes.progressBar),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.progressBar),
              child: LinearProgressIndicator(value: progress.clamp(0, 1), minHeight: AppSizes.progressBar),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [body]),
      ),
    );
  }
}

class _IntroView extends StatelessWidget {
  const _IntroView({required this.trick, required this.type, required this.onNext});

  final Trick trick;
  final AppTypography type;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = context.colors;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        const Character(CharacterKind.saffour, CharacterMood.welcome, size: 96),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: SpeechBubble(child: MathText(trick.saffour, style: context.type.body)),
          ),
        ),
      ]),
      const SizedBox(height: AppSpacing.md),
      MathText(trick.title, style: type.headline.copyWith(fontSize: 26)),
      if (trick.term != null) ...[
        const SizedBox(height: AppSpacing.xxs),
        Text(trick.term!, style: context.type.label.copyWith(color: scheme.primary)),
      ],
      const SizedBox(height: AppSpacing.xxs),
      MathText(trick.tagline, style: type.lessonBody.copyWith(color: c.textSecondary)),
      const SizedBox(height: AppSpacing.lg),
      Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(color: c.hintContainer, borderRadius: AppRadius.card),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('معيار يشرح: ليش تشتغل؟', style: context.type.titleSmall.copyWith(color: scheme.primary)),
              const SizedBox(height: AppSpacing.xxs),
              MathText(trick.why, style: type.lessonBody.copyWith(color: c.onHintContainer)),
            ]),
          ),
          const SizedBox(width: AppSpacing.xs),
          const Character(CharacterKind.meyar, CharacterMood.thinking, size: AppSizes.characterSm),
        ]),
      ),
      const SizedBox(height: AppSpacing.lg),
      FilledButton(
        onPressed: onNext,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
        child: const Text('وريني مثال'),
      ),
    ]);
  }
}

class _ExampleView extends StatelessWidget {
  const _ExampleView({required this.trick, required this.type, required this.onNext});

  final Trick trick;
  final AppTypography type;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = context.colors;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Row(children: [InfoChip(label: 'مثال خطوة خطوة')]),
      const SizedBox(height: AppSpacing.md),
      SurfaceCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, s) in trick.steps.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: scheme.primaryContainer,
                child: Text('${i + 1}', style: context.type.label.copyWith(color: scheme.onPrimaryContainer)),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: MathText(s, style: type.lessonBody)),
            ]),
          ],
        ]),
      ),
      const SizedBox(height: AppSpacing.md),
      Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: AppRadius.card,
          border: Border.all(color: c.palette.outline),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('انتبه', style: context.type.titleSmall.copyWith(color: scheme.primary)),
          const SizedBox(height: AppSpacing.xxs),
          MathText(trick.tip, style: type.lessonBody),
        ]),
      ),
      const SizedBox(height: AppSpacing.lg),
      FilledButton(
        onPressed: onNext,
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
        child: const Text('جرّب بنفسك'),
      ),
    ]);
  }
}

class _DoneView extends ConsumerStatefulWidget {
  const _DoneView({required this.lib, required this.trick, required this.coveredBefore, required this.wasDone});

  final TricksLibrary lib;
  final Trick trick;
  final Set<(int, int)> coveredBefore;
  final bool wasDone;

  @override
  ConsumerState<_DoneView> createState() => _DoneViewState();
}

class _DoneViewState extends ConsumerState<_DoneView> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: AppMotion.celebrate);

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
    final lib = widget.lib;
    final done = ref.watch(progressProvider.select((p) => p.tricksDone));
    final covered = lib.coveredBy(done.keys);
    final fresh = covered.difference(widget.coveredBefore);
    final remaining = TricksLibrary.remainingFacts(covered, commutative: done.containsKey(TricksLibrary.commutativeId));
    final next = lib.after(widget.trick.id);
    final type = context.type;
    final reduced = AppMotion.reduced(context);
    final isCommutative = widget.trick.id == TricksLibrary.commutativeId;

    final String gridNote;
    if (fresh.isNotEmpty) {
      gridNote = 'جدولك تلوّن فيه ${fresh.length} خانة جديدة! ${remainingLine(remaining)}';
    } else if (isCommutative && !widget.wasDone) {
      gridNote = 'من الحين كل حقيقتين مقلوبتين تنحسب وحدة. ${remainingLine(remaining)}';
    } else {
      gridNote = remainingLine(remaining);
    }

    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: ZeroRings()),
        if (!reduced) Positioned.fill(child: IgnorePointer(child: Confetti(animation: _c))),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: Column(children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(children: [
                      ScaleTransition(
                        scale: CurvedAnimation(parent: _c, curve: AppMotion.pop),
                        child: const Character(CharacterKind.saffour, CharacterMood.celebrate, size: 140),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text('حيلة جديدة في صندوقك!', style: type.headline, textAlign: TextAlign.center),
                      const SizedBox(height: AppSpacing.xxs),
                      MathText(widget.trick.title, style: type.title, textAlign: TextAlign.center),
                      const SizedBox(height: AppSpacing.md),
                      if (widget.trick.group == 'multiply') ...[
                        SurfaceCard(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: SizedBox(width: 260, child: TimesGrid(covered: covered, highlight: fresh, showNumbers: false)),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(gridNote, style: type.body, textAlign: TextAlign.center),
                      ] else
                        Text('القسمة صارت أسهل: كل حقيقة ضرب تعرفها تعطيك قسمتين.',
                            style: type.body, textAlign: TextAlign.center),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              FilledButton(
                onPressed: () => next != null
                    ? openTrick(context, next.id, replace: true)
                    : Navigator.of(context).pop(),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
                child: Text(next != null ? 'الحيلة الجاية' : 'ارجع للصندوق'),
              ),
              if (next != null)
                TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('ارجع للصندوق')),
            ]),
          ),
        ),
      ]),
    );
  }
}
