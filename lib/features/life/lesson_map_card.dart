import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/life_content.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/math_text.dart';
import '../../progress/progress_controller.dart';

/// «خريطة الدرس»: القاعدة بجملة، ليش صحيحة، الصورة اللي تذكّرك، مثال، والفخ.
/// [compact] ← القاعدة والمثال بس (للتذكير السريع في المراجعة).
class LessonMapCardView extends ConsumerWidget {
  const LessonMapCardView({super.key, required this.lessonId, this.compact = false, this.title});

  final String lessonId;
  final bool compact;
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final card = ref.watch(lifeProvider).value?.lesson(lessonId)?.map;
    if (card == null) return const SizedBox.shrink();
    return LessonMapCardBody(card: card, compact: compact, title: title);
  }
}

class LessonMapCardBody extends StatelessWidget {
  const LessonMapCardBody({super.key, required this.card, this.compact = false, this.title});

  final LessonMapCard card;
  final bool compact;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = context.colors;
    final type = context.type;
    final body = type.body;

    Widget row(String label, String text, {Color? color, AppIcons? icon}) => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 4,
              height: 40,
              margin: const EdgeInsetsDirectional.only(end: AppSpacing.sm, top: 2),
              decoration: BoxDecoration(color: color ?? scheme.primary, borderRadius: AppRadius.chip),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: type.label.copyWith(color: color ?? scheme.primary, fontWeight: FontWeight.w700)),
                MathText(text, style: body),
              ]),
            ),
          ]),
        );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: scheme.primary.withValues(alpha: 0.45), width: AppBorders.normal),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            AppIcon(AppIcons.map, size: AppSizes.iconSm, color: scheme.primary),
            const SizedBox(width: AppSpacing.xs),
            Text(title ?? 'خريطة الدرس', style: type.titleSmall.copyWith(color: scheme.primary)),
          ]),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: AppRadius.button),
            child: MathText(card.rule, style: type.title.copyWith(color: scheme.onPrimaryContainer, fontSize: 19)),
          ),
          if (!compact) ...[
            row('ليش؟', card.why),
            row('تخيّل', card.picture, color: c.accent),
          ],
          row('مثال', card.example),
          if (!compact) row('انتبه', card.trap, color: c.wrong),
        ],
      ),
    );
  }
}
