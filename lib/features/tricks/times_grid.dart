import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/tricks_content.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/math_text.dart';
import '../../progress/progress_controller.dart';

/// «جدولك»: جدول الضرب 10×10. الخانة تتلوّن لما تخلص حيلة تغطيها،
/// فيشوف المتعلّم بعينه إن اللي باقي يحتاج حفظ قليل.
class TimesGrid extends StatelessWidget {
  const TimesGrid({
    super.key,
    required this.covered,
    this.highlight = const {},
    this.showNumbers = true,
  });

  final Set<(int, int)> covered;

  /// خانات جديدة (لحظة إنجاز): تتلوّن بالعنبري.
  final Set<(int, int)> highlight;
  final bool showNumbers;

  static const n = TricksLibrary.gridSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = context.colors;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(builder: (context, box) {
        final cell = (box.maxWidth / (n + 1)).floorToDouble();
        final font = cell * 0.36;
        Widget label(String s) => SizedBox(
              width: cell,
              height: cell,
              child: Center(
                child: Text(s, style: context.type.label.copyWith(fontSize: font, color: scheme.primary, fontWeight: FontWeight.w700)),
              ),
            );
        return Semantics(
          label: 'جدولك: ${covered.length} من ${n * n} خانة ملوّنة',
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(width: cell, height: cell, child: Center(child: Text('×', style: TextStyle(fontSize: font, color: c.textSecondary)))),
              for (var b = 1; b <= n; b++) label('$b'),
            ]),
            for (var a = 1; a <= n; a++)
              Row(mainAxisSize: MainAxisSize.min, children: [
                label('$a'),
                for (var b = 1; b <= n; b++)
                  _Cell(
                    size: cell,
                    value: a * b,
                    state: highlight.contains((a, b))
                        ? _CellState.fresh
                        : (covered.contains((a, b)) ? _CellState.learned : _CellState.empty),
                    showNumber: showNumbers,
                    fontSize: font,
                  ),
              ]),
          ]),
        );
      }),
    );
  }
}

enum _CellState { empty, learned, fresh }

class _Cell extends StatelessWidget {
  const _Cell({required this.size, required this.value, required this.state, required this.showNumber, required this.fontSize});

  final double size;
  final int value;
  final _CellState state;
  final bool showNumber;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (bg, fg) = switch (state) {
      _CellState.empty => (scheme.surfaceContainerHighest, c.textDisabled),
      // أقوى من primaryContainer عشان يبان الفرق حتى في الجدول الصغير.
      _CellState.learned => (scheme.primary.withValues(alpha: dark ? 0.45 : 0.32), scheme.onSurface),
      _CellState.fresh => (c.achievementContainer, c.onAchievementContainer),
    };
    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.standard),
      width: size,
      height: size,
      margin: EdgeInsets.zero,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.18),
        border: Border.all(color: scheme.surface, width: 1.5),
      ),
      child: showNumber && state != _CellState.empty
          ? Center(
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Text('$value', style: context.type.label.copyWith(fontSize: fontSize, color: fg)),
                ),
              ),
            )
          : null,
    );
  }
}

/// سطر «باقي لك كذا حقيقة».
String remainingLine(int remaining) => switch (remaining) {
      0 => 'جدولك اكتمل! ما باقي شي تحفظه حفظ أعمى.',
      1 => 'باقي لك حقيقة وحدة بس تحفظها.',
      2 => 'باقي لك حقيقتين بس تحفظهم.',
      <= 10 => 'باقي لك $remaining حقائق بس تحفظها.',
      _ => 'باقي لك $remaining حقيقة تحفظها.',
    };

Future<void> openTimesGrid(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TimesGridScreen()));

/// «جدولك» كامل مع الشرح.
class TimesGridScreen extends ConsumerWidget {
  const TimesGridScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib = ref.watch(tricksProvider).value ?? TricksLibrary.empty;
    final done = ref.watch(progressProvider.select((p) => p.tricksDone));
    final covered = lib.coveredBy(done.keys);
    final commutative = done.containsKey(TricksLibrary.commutativeId);
    final remaining = TricksLibrary.remainingFacts(covered, commutative: commutative);
    final scheme = Theme.of(context).colorScheme;
    final type = context.type;
    return Scaffold(
      appBar: AppBar(title: const Text('جدولك')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, 0, AppSpacing.screenPadding, AppSpacing.xxl),
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Character(CharacterKind.saffour, remaining == 0 ? CharacterMood.celebrate : CharacterMood.encourage,
                size: AppSizes.characterSm + 16),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: SpeechBubble(child: Text(remainingLine(remaining))),
              ),
            ),
          ]),
          const SizedBox(height: AppSpacing.md),
          SurfaceCard(padding: const EdgeInsets.all(AppSpacing.sm), child: TimesGrid(covered: covered)),
          const SizedBox(height: AppSpacing.md),
          Row(children: [
            _Legend(
                color: scheme.primary.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.45 : 0.32),
                label: 'تعرفه بحيلة'),
            const SizedBox(width: AppSpacing.md),
            _Legend(color: scheme.surfaceContainerHighest, label: 'باقي'),
          ]),
          const SizedBox(height: AppSpacing.md),
          MathText(
            commutative
                ? 'وبما إنك تعرف حيلة «اقلبها»، كل حقيقتين مقلوبتين مثل 3 × 7 و7 × 3 تنحسب وحدة.'
                : 'كل حيلة تخلصها تلوّن خانات في الجدول. وحيلة «اقلبها» تخلّي الحقائق المقلوبة تنحسب وحدة.',
            style: type.body.copyWith(color: context.colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 18, height: 18, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: AppSpacing.xxs),
        Text(label, style: context.type.caption.copyWith(fontSize: 14)),
      ]);
}
