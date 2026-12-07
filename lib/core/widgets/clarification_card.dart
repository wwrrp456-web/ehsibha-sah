import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/clarifications.dart';
import '../../progress/progress_controller.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'character.dart';
import 'math_text.dart';

/// بطاقة «توضيح من معيار»: عنوان (سؤال المبتدئ) يفتح التوضيح والمثال.
/// الأولوية العالية مفتوحة من البداية، والباقي مطوي.
class ClarificationCard extends StatefulWidget {
  const ClarificationCard({super.key, required this.clarification, this.textScale = 1});

  final Clarification clarification;
  final double textScale;

  @override
  State<ClarificationCard> createState() => _ClarificationCardState();
}

class _ClarificationCardState extends State<ClarificationCard> {
  late bool _open = widget.clarification.isHigh;

  @override
  Widget build(BuildContext context) {
    final c = widget.clarification;
    final scheme = Theme.of(context).colorScheme;
    final colors = context.colors;
    final body = context.type.body.copyWith(
      color: colors.onHintContainer,
      fontSize: (context.type.body.fontSize ?? 16) * widget.textScale,
      height: 1.6,
    );
    return Semantics(
      container: true,
      label: 'توضيح من معيار',
      child: Material(
        color: colors.hintContainer,
        borderRadius: AppRadius.card,
        child: InkWell(
          borderRadius: AppRadius.card,
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  const Character(CharacterKind.meyar, CharacterMood.thinking, size: 40),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('توضيح من معيار', style: context.type.caption.copyWith(color: scheme.primary)),
                        MathText(c.title, style: context.type.titleSmall.copyWith(color: colors.onHintContainer)),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: AppMotion.of(context, AppMotion.quick),
                    child: Icon(Icons.expand_more, color: scheme.primary),
                  ),
                ]),
                AnimatedSize(
                  duration: AppMotion.of(context, AppMotion.standard),
                  curve: AppMotion.easeStandard,
                  alignment: Alignment.topCenter,
                  child: _open
                      ? Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              MathText(c.body, style: body),
                              const SizedBox(height: AppSpacing.xs),
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                decoration: BoxDecoration(color: scheme.surface, borderRadius: AppRadius.input),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text('مثال من الحياة', style: context.type.caption.copyWith(color: scheme.primary)),
                                    const SizedBox(height: 2),
                                    MathText(c.example, style: body.copyWith(color: scheme.onSurface)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// كل توضيحات موضع معيّن تحت بعض (أو لا شيء لو ما فيه).
class ClarificationsAt extends ConsumerWidget {
  const ClarificationsAt({
    super.key,
    required this.lessonId,
    required this.anchors,
    this.index,
    this.textScale = 1,
    this.padding = const EdgeInsets.only(top: AppSpacing.sm),
  });

  final String lessonId;
  final List<ClarificationAnchor> anchors;
  final int? index;
  final double textScale;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(clarificationsProvider).value ?? Clarifications.empty;
    final list = [for (final a in anchors) ...all.at(lessonId, a, index)];
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final c in list)
          Padding(padding: padding, child: ClarificationCard(key: ValueKey(c.id), clarification: c, textScale: textScale)),
      ],
    );
  }
}
