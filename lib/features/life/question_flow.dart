import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/life_content.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/choice_grid.dart';
import '../../core/widgets/math_text.dart';
import '../../platform/sound_service.dart';

/// سؤال واحد بخيارات («من حياتك» والمراجعة). أول غلطة ← تلميح (لو موجود)،
/// ثاني غلطة أو الإجابة الصحيحة ← الشرح وزر «التالي».
class QuestionFlow extends ConsumerStatefulWidget {
  const QuestionFlow({
    super.key,
    required this.question,
    required this.type,
    required this.nextLabel,
    required this.onNext,
    this.afterWrong,
    this.onAnswered,
  });

  final LifeQuestion question;
  final AppTypography type;
  final String nextLabel;

  /// [firstTry] true لو جاوب صح من أول محاولة.
  final ValueChanged<bool> onNext;

  /// يُستدعى مرة وحدة لما يخلص السؤال (صح أو انكشف الجواب).
  final ValueChanged<bool>? onAnswered;

  /// شي يظهر بعد الغلط (مثلاً بطاقة «تذكّر» من خريطة الدرس).
  final Widget? afterWrong;

  @override
  ConsumerState<QuestionFlow> createState() => _QuestionFlowState();
}

class _QuestionFlowState extends ConsumerState<QuestionFlow> {
  List<int> _picks = [];
  int? _shake;

  LifeQuestion get _q => widget.question;
  bool get _solved => _picks.any(_q.isCorrect);
  int get _wrongs => _picks.where((p) => !_q.isCorrect(p)).length;
  bool get _revealed => !_solved && _wrongs >= 2;
  bool get _done => _solved || _revealed;
  bool get _firstTry => _picks.length == 1 && _solved;

  void _pick(int i) {
    if (_done || _picks.contains(i)) return;
    setState(() {
      _picks = [..._picks, i];
      _shake = _q.isCorrect(i) ? null : i;
    });
    if (_q.isCorrect(i)) {
      HapticFeedback.lightImpact();
      ref.read(soundServiceProvider).play(SoundEffect.correct);
    }
    if (_done) widget.onAnswered?.call(_firstTry);
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.type;
    final c = context.colors;
    final scheme = Theme.of(context).colorScheme;
    final small = type.lessonBody.copyWith(fontSize: 16 * (type.lessonBody.fontSize! / 18));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MathText(_q.q, style: type.title, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.md),
        ChoiceGrid(exercise: _q, picks: _picks, revealed: _revealed, shake: _shake, type: type, onPick: _pick),
        const SizedBox(height: AppSpacing.md),
        if (!_done && _wrongs == 1)
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(color: c.hintContainer, borderRadius: AppRadius.card),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('تلميح من معيار', style: context.type.titleSmall.copyWith(color: scheme.primary)),
                  const SizedBox(height: AppSpacing.xxs),
                  MathText(_q.hint ?? 'ارجع للموقف واقرأه مرة ثانية بهدوء. جرّب مرة ثانية!',
                      style: small.copyWith(color: c.onHintContainer)),
                ]),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Character(CharacterKind.meyar, CharacterMood.encourage, size: AppSizes.characterSm),
            ]),
          ),
        if (_done) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: _solved ? c.achievementContainer : scheme.primaryContainer,
              borderRadius: AppRadius.card,
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                AppIcon(AppIcons.correct, size: AppSizes.iconSm, color: _solved ? c.achievementStrong : scheme.primary),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _solved
                      ? Text(_firstTry ? 'صح عليك!' : 'وصلت لها!', style: context.type.titleSmall)
                      : MathText('الجواب: ${_q.correctChoice}',
                          style: context.type.titleSmall.copyWith(color: scheme.primary)),
                ),
              ]),
              const SizedBox(height: AppSpacing.xxs),
              MathText(_q.explain, style: small.copyWith(color: _solved ? c.onAchievementContainer : scheme.onPrimaryContainer)),
            ]),
          ),
          if (!_firstTry && widget.afterWrong != null) ...[const SizedBox(height: AppSpacing.sm), widget.afterWrong!],
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: () => widget.onNext(_firstTry),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
            child: Text(widget.nextLabel),
          ),
        ],
      ],
    );
  }
}
