import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/content_repository.dart';
import '../../content/life_content.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/math_text.dart';
import '../../progress/progress_controller.dart';
import '../life/lesson_map_card.dart';

Future<void> openMaps(BuildContext context, {int? unitId}) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => MapsScreen(initialUnit: unitId)));

/// «خرائطي»: خريطة كل وحدة (الفكرة الكبيرة + كيف تبني الدروس على بعض)،
/// وبطاقة «خريطة الدرس» لكل درس خلّصته.
class MapsScreen extends ConsumerStatefulWidget {
  const MapsScreen({super.key, this.initialUnit});

  final int? initialUnit;

  @override
  ConsumerState<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends ConsumerState<MapsScreen> {
  late int _unit = widget.initialUnit ?? 1;

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider).value;
    final life = ref.watch(lifeProvider).value;
    final progress = ref.watch(progressProvider);
    final type = context.type;
    final scheme = Theme.of(context).colorScheme;
    if (content == null || life == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final unit = content.unit(_unit) ?? content.units.first;
    final map = life.unit(unit.unitId);

    return Scaffold(
      appBar: AppBar(title: const Text('خرائطي')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, 0, AppSpacing.screenPadding, AppSpacing.xxl),
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final u in content.units)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                    child: ChoiceChip(
                      label: Text('${u.unitId}. ${u.titleAr}'),
                      selected: u.unitId == unit.unitId,
                      onSelected: (_) => setState(() => _unit = u.unitId),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (map != null)
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: AppRadius.card),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('الفكرة الكبيرة للوحدة', style: type.label.copyWith(color: scheme.primary, fontWeight: FontWeight.w700)),
                const SizedBox(height: AppSpacing.xxs),
                MathText(map.bigIdea, style: type.title.copyWith(color: scheme.onPrimaryContainer)),
              ]),
            ),
          const SizedBox(height: AppSpacing.md),
          for (final (i, lesson) in unit.lessons.indexed) ...[
            if (i > 0) _Link(links: map?.linksTo(lesson.id) ?? const [], content: content),
            _LessonNode(
              lesson: lesson,
              card: life.lesson(lesson.id)?.map,
              done: progress.isLessonCompleted(lesson.id),
            ),
          ],
        ],
      ),
    );
  }
}

/// السهم بين درسين: كيف يبني هذا الدرس على اللي قبله.
class _Link extends StatelessWidget {
  const _Link({required this.links, required this.content});

  final List<UnitMapLink> links;
  final ContentLibrary content;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 40,
          child: Center(child: Container(width: 3, color: scheme.primary.withValues(alpha: 0.35))),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final l in links)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: MathText(
                    links.length > 1 || content.lesson(l.from)?.number != (content.lesson(l.to)?.number ?? 0) - 1
                        ? 'من «${content.lesson(l.from)?.titleAr}»: ${l.text}'
                        : l.text,
                    style: context.type.caption.copyWith(fontSize: 14, color: context.colors.textSecondary),
                  ),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _LessonNode extends StatelessWidget {
  const _LessonNode({required this.lesson, required this.card, required this.done});

  final Lesson lesson;
  final LessonMapCard? card;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = context.colors;
    final type = context.type;
    final open = done && card != null;
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: AppRadius.card,
        onTap: open
            ? () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => SafeArea(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, 0, AppSpacing.screenPadding, AppSpacing.lg),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(lesson.titleAr, style: type.title),
                        const SizedBox(height: AppSpacing.sm),
                        LessonMapCardBody(card: card!),
                      ]),
                    ),
                  ),
                )
            : null,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: done ? scheme.primary : scheme.surfaceContainerHighest,
              child: done
                  ? AppIcon(AppIcons.correct, size: 18, color: scheme.onPrimary)
                  : Text('${lesson.number}', style: type.label.copyWith(color: c.textSecondary)),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(lesson.titleAr, style: type.titleSmall.copyWith(color: done ? null : c.textSecondary)),
                const SizedBox(height: 2),
                if (open)
                  MathText(card!.rule, style: type.body)
                else
                  Text(done ? 'خلّصته' : 'خلّص الدرس عشان تنفتح خريطته',
                      style: type.caption.copyWith(fontSize: 14, color: c.textDisabled)),
              ]),
            ),
            if (open) Icon(Icons.chevron_left, color: c.textSecondary),
          ]),
        ),
      ),
    );
  }
}
