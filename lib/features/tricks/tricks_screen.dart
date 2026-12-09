import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/tricks_content.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/math_text.dart';
import '../../progress/progress_controller.dart';
import 'challenge_screen.dart';
import 'times_grid.dart';
import 'trick_screen.dart';

Future<void> openTricks(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TricksScreen()));

/// «صندوق الحيل»: حيل جدول الضرب والقسمة، و«جدولك»، و«التحدي السريع».
/// مفتوح دايماً، وما يقفل ولا يفتح شي في الدروس.
class TricksScreen extends ConsumerWidget {
  const TricksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib = ref.watch(tricksProvider).value;
    final progress = ref.watch(progressProvider);
    if (lib == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final done = progress.tricksDone;
    final doneCount = lib.tricks.where((t) => done.containsKey(t.id)).length;
    final covered = lib.coveredBy(done.keys);
    final remaining =
        TricksLibrary.remainingFacts(covered, commutative: done.containsKey(TricksLibrary.commutativeId));
    final type = context.type;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(lib.title)),
      body: lib.isEmpty
          ? const Center(child: Text('ما قدرنا نفتح صندوق الحيل.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, 0, AppSpacing.screenPadding, AppSpacing.xxl),
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: AppRadius.card),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                    const Character(CharacterKind.saffour, CharacterMood.welcome, size: 88),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(lib.subtitle, style: type.titleSmall.copyWith(color: scheme.onPrimaryContainer)),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(lib.intro, style: type.body.copyWith(color: scheme.onPrimaryContainer)),
                        const SizedBox(height: AppSpacing.xs),
                        Text('خلّصت $doneCount من ${lib.tricks.length}',
                            style: type.label.copyWith(color: scheme.primary, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: AppSpacing.md),
                _GridCard(covered: covered, remaining: remaining),
                const SizedBox(height: AppSpacing.md),
                _ChallengeCard(best: progress.trickChallengeBest),
                for (final g in lib.groups) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                    Text(g.title, style: type.title),
                    const SizedBox(width: AppSpacing.xs),
                    Directionality(textDirection: TextDirection.ltr, child: Text('(${g.term})', style: type.termEn)),
                  ]),
                  const SizedBox(height: AppSpacing.xs),
                  for (final t in lib.inGroup(g.id)) ...[
                    _TrickTile(
                      trick: t,
                      number: lib.tricks.indexOf(t) + 1,
                      done: done.containsKey(t.id),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                ],
              ],
            ),
    );
  }
}

class _GridCard extends StatelessWidget {
  const _GridCard({required this.covered, required this.remaining});

  final Set<(int, int)> covered;
  final int remaining;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: AppRadius.card,
        onTap: () => openTimesGrid(context),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(children: [
            SizedBox(width: 110, child: TimesGrid(covered: covered, showNumbers: false)),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('جدولك', style: type.titleSmall),
                const SizedBox(height: AppSpacing.xxs),
                Text(remainingLine(remaining), style: type.body),
                const SizedBox(height: AppSpacing.xxs),
                Text('كل حيلة تلوّن جزء منه', style: type.caption.copyWith(fontSize: 14)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.best});

  final int? best;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final c = context.colors;
    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Character(CharacterKind.meyar, CharacterMood.welcome, size: AppSizes.characterSm),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('التحدي السريع', style: type.titleSmall),
              const SizedBox(height: AppSpacing.xxs),
              Text('${TricksChallenge.length} أسئلة ضرب وقسمة مخلوطة. بدون وقت، خذ راحتك.', style: type.body),
            ]),
          ),
        ]),
        if (best != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Row(children: [
            AppIcon(AppIcons.star, size: 18, color: c.achievementStrong),
            const SizedBox(width: AppSpacing.xxs),
            Expanded(child: Text('أحسن نتيجة: $best من ${TricksChallenge.length}', style: type.label)),
          ]),
        ],
        const SizedBox(height: AppSpacing.sm),
        FilledButton(
          onPressed: () => openChallenge(context),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeightSmall)),
          child: const Text('ابدأ التحدي'),
        ),
      ]),
    );
  }
}

class _TrickTile extends StatelessWidget {
  const _TrickTile({required this.trick, required this.number, required this.done});

  final Trick trick;
  final int number;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final scheme = Theme.of(context).colorScheme;
    final c = context.colors;
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: AppRadius.card,
        onTap: () => openTrick(context, trick.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          child: Row(children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: done ? c.achievementContainer : scheme.primaryContainer,
              child: done
                  ? AppIcon(AppIcons.correct, size: AppSizes.iconSm, color: c.achievementStrong)
                  : Text('$number', style: type.label.copyWith(color: scheme.onPrimaryContainer, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                MathText(trick.title, style: type.titleSmall),
                const SizedBox(height: 2),
                MathText(trick.tagline, style: type.caption.copyWith(fontSize: 14)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
