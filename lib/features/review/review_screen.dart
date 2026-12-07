import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/common.dart';
import '../../progress/models/progress.dart';
import '../../progress/progress_controller.dart';
import '../../review/spaced_review.dart';
import '../life/lesson_map_card.dart';
import '../life/question_flow.dart';

Future<void> openReview(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ReviewScreen()));

/// المراجعة اليومية (حوالي 5 دقايق): دروس مستحقة بسؤالين أو ثلاثة لكل درس.
/// بعد الغلط تظهر «خريطة الدرس» مختصرة عشان تثبت القاعدة.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  List<ReviewQuestion>? _session;
  int _index = 0;

  /// الدرس ← (صح من أول مرة، المجموع) في هذي الجلسة.
  final Map<String, (int, int)> _score = {};
  final Set<String> _recorded = {};

  List<ReviewQuestion>? _build() {
    if (_session != null) return _session;
    final content = ref.read(contentProvider).value;
    final life = ref.read(lifeProvider).value;
    if (content == null || life == null) return null;
    return _session = SpacedReview.buildSession(ref.read(progressProvider), ref.read(clockProvider)(), content, life);
  }

  Future<void> _answered(ReviewQuestion rq, bool firstTry) async {
    final (c, t) = _score[rq.lessonId] ?? (0, 0);
    _score[rq.lessonId] = (c + (firstTry ? 1 : 0), t + 1);
  }

  Future<void> _next() async {
    final session = _session!;
    final rq = session[_index];
    final lastOfLesson = _index == session.length - 1 || session[_index + 1].lessonId != rq.lessonId;
    if (lastOfLesson && _recorded.add(rq.lessonId)) {
      final (c, t) = _score[rq.lessonId] ?? (0, 0);
      await ref.read(progressProvider.notifier).recordReview(rq.lessonId, correct: c, total: t);
    }
    if (!mounted) return;
    setState(() => _index++);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(contentProvider);
    ref.watch(lifeProvider);
    final session = _build();
    if (session == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final scale = ref.watch(settingsProvider.select((s) => s.lessonTextScale));
    final type = context.lessonType(scale);

    final Widget body;
    if (session.isEmpty) {
      body = const _Empty();
    } else if (_index >= session.length) {
      body = _Summary(score: _score);
    } else {
      final rq = session[_index];
      final lesson = ref.read(contentProvider).value!.lesson(rq.lessonId)!;
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ClipRRect(
          borderRadius: AppRadius.chip,
          child: LinearProgressIndicator(value: _index / session.length, minHeight: AppSizes.progressBar),
        ),
        const SizedBox(height: AppSpacing.md),
        SurfaceCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Align(alignment: AlignmentDirectional.centerStart, child: InfoChip(label: lesson.titleAr)),
            const SizedBox(height: AppSpacing.md),
            QuestionFlow(
              key: ValueKey('review-$_index'),
              question: rq.question,
              type: type,
              nextLabel: _index == session.length - 1 ? 'خلّص المراجعة' : 'التالي',
              onAnswered: (firstTry) => _answered(rq, firstTry),
              onNext: (_) => _next(),
              afterWrong: LessonMapCardView(lessonId: rq.lessonId, compact: true, title: 'تذكّر القاعدة'),
            ),
          ]),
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
              Expanded(child: Text('مراجعة اليوم', style: context.type.titleSmall, textAlign: TextAlign.center)),
              IconButton(tooltip: 'إغلاق', onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.close)),
            ]),
          ),
          Expanded(child: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children: [body])),
        ]),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Column(children: [
        const SizedBox(height: AppSpacing.xl),
        const Character(CharacterKind.saffour, CharacterMood.welcome, size: AppSizes.characterMd),
        const SizedBox(height: AppSpacing.md),
        Text('ما عندك مراجعة اليوم', style: context.type.headline, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xs),
        Text('كل درس تخلّصه يرجع لك هنا بعد يوم، ثم 3 أيام، ثم أسبوع، ثم شهر.',
            style: context.type.body.copyWith(color: context.colors.textSecondary), textAlign: TextAlign.center),
      ]);
}

class _Summary extends ConsumerWidget {
  const _Summary({required this.score});

  final Map<String, (int, int)> score;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessons = score.length;
    final right = score.values.fold(0, (s, e) => s + e.$1);
    final total = score.values.fold(0, (s, e) => s + e.$2);
    final next = SpacedReview.nextDueAfterToday(ref.watch(progressProvider), ref.watch(clockProvider)());
    final type = context.type;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: AppSpacing.lg),
      const Center(child: Character(CharacterKind.saffour, CharacterMood.celebrate, size: AppSizes.characterMd)),
      const SizedBox(height: AppSpacing.md),
      Text('خلّصت مراجعة اليوم!', style: type.headline, textAlign: TextAlign.center),
      const SizedBox(height: AppSpacing.xs),
      Text('راجعت $lessons ${lessons == 1 ? 'درس' : 'دروس'}، وجاوبت $right من $total صح من أول مرة.',
          style: type.body, textAlign: TextAlign.center),
      const SizedBox(height: AppSpacing.xs),
      Text(
        right == total
            ? 'ذاكرتك قوية. الدروس هذي بترجع لك بعد فترة أطول.'
            : 'اللي غلطت فيه بيرجع لك أسرع عشان يثبت. هذا الطبيعي، كذا المخ يتعلّم.',
        style: type.body.copyWith(color: context.colors.textSecondary),
        textAlign: TextAlign.center,
      ),
      if (next != null) ...[
        const SizedBox(height: AppSpacing.xs),
        Text('المراجعة الجاية: ${_when(next, ref.watch(clockProvider)())}',
            style: type.label, textAlign: TextAlign.center),
      ],
      const SizedBox(height: AppSpacing.lg),
      FilledButton(
        onPressed: () => Navigator.of(context).maybePop(),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
        child: const Text('تمام'),
      ),
    ]);
  }

  static String _when(String day, DateTime now) {
    final d = parseDayKey(day).difference(DateTime(now.year, now.month, now.day)).inDays;
    if (d <= 1) return 'بكرة';
    if (d == 2) return 'بعد يومين';
    if (d <= 10) return 'بعد $d أيام';
    return 'بعد $d يوم';
  }
}
