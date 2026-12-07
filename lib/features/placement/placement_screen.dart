import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/content_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/math_text.dart';
import '../../progress/progress_controller.dart';
import '../../reports/report.dart';
import '../lesson/lesson_navigation.dart';
import '../reports/report_sheet.dart';

/// يفتح اختبار تحديد المستوى (بداية الاختبار: مقدمة ثم 12 سؤال).
Future<void> openPlacement(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PlacementScreen()));

/// اختبار تحديد المستوى (assets/content/placement_test.json). بدون تصحيح أثناءه،
/// وزر «ما أعرف» بدل التخمين. النتيجة بقاعدة `scoring_rule` في ProgressionRules.
class PlacementScreen extends ConsumerStatefulWidget {
  const PlacementScreen({super.key});

  @override
  ConsumerState<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends ConsumerState<PlacementScreen> {
  /// -1 = المقدمة، وبعدها رقم السؤال.
  int _index = -1;
  List<int?> _answers = const [];
  bool _saving = false;

  Future<void> _skip() async {
    await ref.read(progressProvider.notifier).skipPlacement();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const PlacementResultScreen()));
  }

  Future<void> _answer(PlacementTest test, int? choice) async {
    if (_saving) return;
    _answers = [..._answers]..[_index] = choice;
    if (_index < test.questions.length - 1) {
      setState(() => _index++);
      return;
    }
    setState(() => _saving = true);
    await ref.read(progressProvider.notifier).recordPlacement(test, _answers);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const PlacementResultScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final test = ref.watch(contentProvider).value?.placementTest;
    if (test == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_answers.length != test.questions.length) _answers = List.filled(test.questions.length, null);
    return Scaffold(
      body: SafeArea(child: _index < 0 ? _intro(test) : _question(test)),
    );
  }

  Widget _intro(PlacementTest test) {
    final type = context.type;
    return Column(
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: IconButton(tooltip: 'إغلاق', onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.close)),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              const Center(child: Character(CharacterKind.saffour, CharacterMood.welcome, size: AppSizes.characterLg)),
              const SizedBox(height: AppSpacing.md),
              Text(test.titleAr, style: type.display.copyWith(fontSize: 32), textAlign: TextAlign.center),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(test.titleEn, style: type.termEn, textAlign: TextAlign.center),
              ),
              const SizedBox(height: AppSpacing.md),
              SpeechBubble(child: Text(test.instructions)),
              const SizedBox(height: AppSpacing.sm),
              Text('ولا يهمك لو ما عرفت: الهدف نعرف من وين نبدأ، مو نحاسبك.',
                  style: type.caption.copyWith(fontSize: 14), textAlign: TextAlign.center),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding, 0, AppSpacing.screenPadding, AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const ValueKey('placement-start'),
                onPressed: () => setState(() => _index = 0),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
                child: const Text('ابدأ الاختبار'),
              ),
              TextButton(
                key: const ValueKey('placement-skip'),
                onPressed: _skip,
                child: const Text('ابدأ من الصفر'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _question(PlacementTest test) {
    final total = test.questions.length;
    final q = test.questions[_index];
    final scheme = Theme.of(context).colorScheme;
    final type = context.lessonType(ref.watch(settingsProvider.select((s) => s.lessonTextScale)));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.xs, AppSpacing.xs, 0),
          child: Row(children: [
            IconButton(
              tooltip: 'بلّغ عن خطأ',
              onPressed: () => openReportSheet(context,
                  lessonId: 'placement', questionIndex: _index, kind: ReportKind.placement),
              icon: const AppIcon(AppIcons.report, size: AppSizes.iconSm),
            ),
            Expanded(
              child: Row(children: [
                for (var i = 0; i < total; i++)
                  Expanded(
                    child: Container(
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.chip,
                        color: i <= _index ? scheme.primary : scheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(width: AppSpacing.sm),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text('${_index + 1}/$total', style: context.type.label.copyWith(color: context.colors.textSecondary)),
            ),
            IconButton(tooltip: 'إغلاق', onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.close)),
          ]),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              SurfaceCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(children: [
                  Text('السؤال ${_index + 1} من $total', style: context.type.caption),
                  const SizedBox(height: AppSpacing.sm),
                  MathText(q.q,
                      key: ValueKey('placement-q-$_index'),
                      style: type.title.copyWith(fontSize: (type.title.fontSize ?? 20) * 1.15),
                      textAlign: TextAlign.center),
                ]),
              ),
              const SizedBox(height: AppSpacing.md),
              for (var i = 0; i < q.choices.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: OutlinedButton(
                    key: ValueKey('placement-choice-$i'),
                    onPressed: _saving ? null : () => _answer(test, i),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(64)),
                    child: MathText(q.choices[i], style: type.title, textAlign: TextAlign.center),
                  ),
                ),
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                key: const ValueKey('placement-dontknow'),
                onPressed: _saving ? null : () => _answer(test, null),
                child: Text(test.dontKnowLabel),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// نتيجة تحديد المستوى: صفّور يقول من وين نبدأ.
class PlacementResultScreen extends ConsumerWidget {
  const PlacementResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(contentProvider).value;
    final placement = ref.watch(progressProvider.select((p) => p.placement));
    if (content == null || placement == null) return const Scaffold();
    final unit = content.unit(placement.startUnit) ?? content.units.first;
    final type = context.type;
    final skipped = placement.skippedTest;
    final fromZero = unit.unitId == content.units.first.unitId;
    final title = skipped ? 'نبدأ من الصفر!' : (fromZero ? 'نبدأ من الأول' : 'ابتداءً من الوحدة ${unit.unitId}');
    final body = skipped
        ? 'ولا يهمك، خطوة خطوة وبأمثلة من حياتك.'
        : fromZero
            ? 'البداية الصح هي من الأساس. ما فيه أي استعجال.'
            : 'الوحدات قبلها صارت «متجاوزة»: تقدر ترجع لها أي وقت وتراجعها.';

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(children: [
                      Character(CharacterKind.saffour, fromZero ? CharacterMood.welcome : CharacterMood.celebrate,
                          size: AppSizes.characterLg),
                      const SizedBox(height: AppSpacing.md),
                      Text(title, key: const ValueKey('placement-result-title'),
                          style: type.display.copyWith(fontSize: 34), textAlign: TextAlign.center),
                      const SizedBox(height: AppSpacing.xs),
                      Text('${unit.titleAr} \u2066(${unit.titleEn})\u2069', style: type.title, textAlign: TextAlign.center),
                      const SizedBox(height: AppSpacing.sm),
                      Text(body, style: type.body.copyWith(color: context.colors.textSecondary), textAlign: TextAlign.center),
                    ]),
                  ),
                ),
              ),
              FilledButton(
                key: const ValueKey('placement-go'),
                onPressed: () => backToMap(context, ref, unit.unitId),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
                child: const Text('يلا نبدأ'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
