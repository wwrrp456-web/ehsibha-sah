import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/math_text.dart';
import '../../progress/progress_controller.dart';
import '../lesson/lesson_complete_screen.dart';
import 'question_flow.dart';

/// «من حياتك»: بعد التمارين، موقف واقعي يحلّه المتعلّم على خطوتين، والقاعدة تطلع منه.
/// ما يقفل الدرس (الدرس اكتمل بالتمارين)، فـ «تخطّى» يروح للإكمال مباشرة.
class LifeScreen extends ConsumerStatefulWidget {
  const LifeScreen({super.key, required this.lessonId, required this.firstTryCorrect, required this.total});

  final String lessonId;
  final int firstTryCorrect;
  final int total;

  @override
  ConsumerState<LifeScreen> createState() => _LifeScreenState();
}

class _LifeScreenState extends ConsumerState<LifeScreen> {
  /// -1 ← قراءة الموقف، 0..n-1 ← السؤال، n ← القاعدة اللي طلعت.
  int _step = -1;

  void _finish() => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => LessonCompleteScreen(
          lessonId: widget.lessonId,
          firstTryCorrect: widget.firstTryCorrect,
          total: widget.total,
        ),
      ));

  @override
  Widget build(BuildContext context) {
    final life = ref.watch(lifeProvider).value?.lesson(widget.lessonId)?.life;
    if (life == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final scale = ref.watch(settingsProvider.select((s) => s.lessonTextScale));
    final type = context.lessonType(scale);
    final n = life.questions.length;
    final scheme = Theme.of(context).colorScheme;

    final story = SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const InfoChip(label: 'من حياتك'),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: Text(life.title, style: context.type.titleSmall, maxLines: 2)),
        ]),
        const SizedBox(height: AppSpacing.md),
        MathText(life.story, style: type.lessonBody),
      ]),
    );

    final Widget body;
    if (_step < 0) {
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          height: 140,
          decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: AppRadius.card),
          child: const Center(child: Character(CharacterKind.saffour, CharacterMood.thinking, size: 110)),
        ),
        const SizedBox(height: AppSpacing.md),
        story,
        const SizedBox(height: AppSpacing.md),
        Text('هذا موقف ممكن يصير لك. حلّه بنفسك على خطوتين، وشوف كيف القاعدة تطلع منه.',
            style: context.type.body.copyWith(color: context.colors.textSecondary), textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          onPressed: () => setState(() => _step = 0),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
          child: const Text('يلا نحلّه'),
        ),
      ]);
    } else if (_step < n) {
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        story,
        const SizedBox(height: AppSpacing.md),
        Text('الخطوة ${_step + 1} من $n', style: context.type.label.copyWith(color: context.colors.textSecondary)),
        const SizedBox(height: AppSpacing.xs),
        QuestionFlow(
          key: ValueKey('life-${widget.lessonId}-$_step'),
          question: life.questions[_step],
          type: type,
          nextLabel: _step == n - 1 ? 'وش طلع معنا؟' : 'الخطوة الجاية',
          onNext: (_) => setState(() => _step++),
        ),
      ]);
    } else {
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          const Character(CharacterKind.meyar, CharacterMood.celebrate, size: 96),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: SpeechBubble(child: Text('حليت موقف حقيقي! هذي القاعدة اللي طلعت منه:', style: context.type.body)),
            ),
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: AppRadius.card),
          child: MathText(life.takeaway, style: type.title.copyWith(color: scheme.onPrimaryContainer)),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _finish,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
          child: const Text('شوف خريطة الدرس'),
        ),
      ]);
    }

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xxs),
            child: Row(children: [
              const SizedBox(width: 48),
              Expanded(child: Text('من حياتك', style: context.type.titleSmall, textAlign: TextAlign.center)),
              TextButton(onPressed: _finish, child: const Text('تخطّى')),
            ]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [body]),
          ),
        ]),
      ),
    );
  }
}
