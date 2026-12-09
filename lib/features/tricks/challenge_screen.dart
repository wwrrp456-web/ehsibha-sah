import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/tricks_content.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/choice_grid.dart';
import '../../core/widgets/math_text.dart';
import '../../platform/sound_service.dart';
import '../../progress/progress_controller.dart';
import 'trick_screen.dart';

/// للاختبارات: بذرة ثابتة عشان الأسئلة تكون نفسها.
final challengeRandomProvider = Provider<math.Random Function()>((ref) => math.Random.new);

Future<void> openChallenge(BuildContext context, {bool replace = false}) {
  final route = MaterialPageRoute<void>(builder: (_) => const ChallengeScreen());
  final nav = Navigator.of(context);
  return replace ? nav.pushReplacement(route) : nav.push(route);
}

/// «التحدي السريع»: 10 أسئلة ضرب وقسمة مخلوطة، محاولة وحدة لكل سؤال،
/// وبعد كل سؤال الحيلة اللي تساعد فيه. بدون مؤقّت (هادي، مو ضغط).
class ChallengeScreen extends ConsumerStatefulWidget {
  const ChallengeScreen({super.key});

  @override
  ConsumerState<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends ConsumerState<ChallengeScreen> {
  List<ChallengeQuestion>? _questions;
  int _index = 0;
  int? _pick;
  int _score = 0;
  bool _saved = false;

  void _ensureQuestions(TricksLibrary lib) {
    _questions ??= TricksChallenge(lib, random: ref.read(challengeRandomProvider)()).generate();
  }

  void _choose(int i) {
    if (_pick != null) return;
    final q = _questions![_index];
    setState(() {
      _pick = i;
      if (q.isCorrect(i)) _score++;
    });
    if (q.isCorrect(i)) {
      HapticFeedback.lightImpact();
      ref.read(soundServiceProvider).play(SoundEffect.correct);
    }
  }

  void _next() {
    setState(() {
      _index++;
      _pick = null;
    });
    if (_index >= _questions!.length && !_saved) {
      _saved = true;
      ref.read(progressProvider.notifier).recordTrickChallenge(_score);
      if (_score >= 8) ref.read(soundServiceProvider).play(SoundEffect.complete);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lib = ref.watch(tricksProvider).value;
    if (lib == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    _ensureQuestions(lib);
    final qs = _questions!;
    final total = qs.length;
    final type = context.type;

    if (_index >= total) {
      return _ResultView(score: _score, total: total, best: ref.watch(progressProvider).trickChallengeBest);
    }

    final q = qs[_index];
    final answered = _pick != null;
    final right = answered && q.isCorrect(_pick!);
    final c = context.colors;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('التحدي السريع'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(AppSizes.progressBar),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.progressBar),
              child: LinearProgressIndicator(value: (_index + (answered ? 1 : 0)) / total, minHeight: AppSizes.progressBar),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [
          Text('سؤال ${_index + 1} من $total', style: type.label.copyWith(color: c.textSecondary)),
          const SizedBox(height: AppSpacing.lg),
          MathText(q.q, style: type.display.copyWith(fontSize: 40), textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.lg),
          ChoiceGrid(
            exercise: q,
            picks: [?_pick],
            revealed: answered && !right,
            shake: answered && !right ? _pick : null,
            type: type,
            onPick: _choose,
          ),
          if (answered) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: right ? c.achievementContainer : scheme.primaryContainer,
                borderRadius: AppRadius.card,
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  AppIcon(AppIcons.correct, size: AppSizes.iconSm, color: right ? c.achievementStrong : scheme.primary),
                  const SizedBox(width: AppSpacing.xs),
                  Text(right ? 'صح عليك!' : 'قريبة! الجواب: ${q.correctChoice}', style: type.titleSmall),
                ]),
                const SizedBox(height: AppSpacing.xxs),
                MathText(q.explain, style: type.body.copyWith(color: right ? c.onAchievementContainer : scheme.onPrimaryContainer)),
                if (!right && q.trickId != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(onPressed: () => openTrick(context, q.trickId!), child: const Text('شوف الحيلة')),
                  ),
              ]),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: _next,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
              child: Text(_index == total - 1 ? 'شوف نتيجتك' : 'التالي'),
            ),
          ],
        ]),
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.score, required this.total, required this.best});

  final int score;
  final int total;
  final int? best;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final great = score >= 8;
    final line = switch (score) {
      _ when score == total => 'كاملة! أنت ملك جدول الضرب.',
      _ when great => 'شغل نظيف! الحيل صارت معك.',
      _ when score >= 5 => 'زين! راجع الحيل اللي غلطت فيها وجرّب مرة ثانية.',
      _ => 'ولا يهمك، كل مرة تصير أسرع. ارجع للحيل وجرّب مرة ثانية.',
    };
    return Scaffold(
      appBar: AppBar(title: const Text('التحدي السريع')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(children: [
                    Character(CharacterKind.saffour, great ? CharacterMood.celebrate : CharacterMood.encourage, size: 150),
                    const SizedBox(height: AppSpacing.md),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text('$score / $total', style: type.display.copyWith(fontSize: 48)),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(line, style: type.title, textAlign: TextAlign.center),
                    if (best != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text('أحسن نتيجة لك: $best من $total', style: type.body.copyWith(color: context.colors.textSecondary)),
                    ],
                  ]),
                ),
              ),
            ),
            FilledButton(
              onPressed: () => openChallenge(context, replace: true),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
              child: const Text('مرة ثانية'),
            ),
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('ارجع للصندوق')),
          ]),
        ),
      ),
    );
  }
}
