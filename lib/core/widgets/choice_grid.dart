import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../content/models/question.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'app_icon.dart';
import 'math_text.dart';

/// خيارات سؤال اختيار من متعدد بنفس شكل التمارين (تُستخدم في التمارين و«من حياتك» والمراجعة).
enum _ChoiceState { normal, correct, wrong, reveal, off }

class ChoiceGrid extends StatelessWidget {
  const ChoiceGrid({
    super.key,
    required this.exercise,
    required this.picks,
    required this.revealed,
    required this.shake,
    required this.type,
    required this.onPick,
  });

  final ChoiceQuestion exercise;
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
