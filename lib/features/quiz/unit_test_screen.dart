import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/content_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/math_text.dart';
import '../../progress/progress_controller.dart';
import '../../reports/report.dart';
import '../reports/report_sheet.dart';
import 'unit_test_result_screen.dart';

/// يفتح اختبار الوحدة لو مفتوح، وإلا رسالة.
void openUnitTest(BuildContext context, WidgetRef ref, int unitId, {bool replace = false}) {
  final rules = ref.read(rulesProvider);
  if (rules == null) return;
  if (!rules.isUnitTestUnlocked(unitId)) {
    showToast(context, Strings.unitTestLocked);
    return;
  }
  final route = MaterialPageRoute<void>(builder: (_) => UnitTestScreen(unitId: unitId));
  replace ? Navigator.of(context).pushReplacement(route) : Navigator.of(context).push(route);
}

/// اختبار نهاية الوحدة (التصميم 05-quiz-question): بدون تلميح ولا تصحيح أثناءه،
/// ويقدر يغيّر جوابه قبل «التالي». النتيجة تطلع في الآخر.
class UnitTestScreen extends ConsumerStatefulWidget {
  const UnitTestScreen({super.key, required this.unitId});

  final int unitId;

  @override
  ConsumerState<UnitTestScreen> createState() => _UnitTestScreenState();
}

class _UnitTestScreenState extends ConsumerState<UnitTestScreen> {
  int _index = 0;
  List<int?> _answers = const [];
  bool _saving = false;

  Future<bool> _confirmExit() async {
    if (_answers.every((a) => a == null)) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تطلع من الاختبار؟'),
        content: const Text('إجاباتك ما بتنحفظ، وتقدر تبدأ الاختبار من جديد أي وقت.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('أكمل الاختبار')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('اطلع')),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _next(Unit unit) async {
    if (_index < unit.unitTest.length - 1) {
      setState(() => _index++);
      return;
    }
    if (_saving) return;
    setState(() => _saving = true);
    final record = await ref.read(progressProvider.notifier).recordUnitTest(unit, _answers);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => UnitTestResultScreen(unitId: unit.unitId, answers: _answers, record: record),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(contentProvider).value?.unit(widget.unitId);
    if (unit == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_answers.length != unit.unitTest.length) _answers = List.filled(unit.unitTest.length, null);
    final q = unit.unitTest[_index];
    final total = unit.unitTest.length;
    final picked = _answers[_index];
    final type = context.lessonType(ref.watch(settingsProvider.select((s) => s.lessonTextScale)));
    final scheme = Theme.of(context).colorScheme;
    final isLast = _index == total - 1;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmExit() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.xs, AppSpacing.xs, 0),
                child: Row(children: [
                  IconButton(
                    tooltip: 'إغلاق',
                    onPressed: () async {
                      if (await _confirmExit() && context.mounted) Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.close),
                  ),
                  IconButton(
                    tooltip: 'بلّغ عن خطأ',
                    onPressed: () => openReportSheet(context,
                        lessonId: q.lessonId, questionIndex: _index, kind: ReportKind.unitTest),
                    icon: const AppIcon(AppIcons.report, size: AppSizes.iconSm),
                  ),
                  Expanded(
                    child: Directionality(
                      // الشرائط تمتلئ من اليمين.
                      textDirection: TextDirection.rtl,
                      child: Row(children: [
                        for (var i = 0; i < total; i++)
                          Expanded(
                            child: AnimatedContainer(
                              duration: AppMotion.of(context, AppMotion.standard),
                              height: 8,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                borderRadius: AppRadius.chip,
                                color: i < _index
                                    ? scheme.primary
                                    : i == _index
                                        ? scheme.primary.withValues(alpha: 0.4)
                                        : scheme.surfaceContainerHighest,
                              ),
                            ),
                          ),
                      ]),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text('${_index + 1}/$total',
                        style: context.type.label.copyWith(color: context.colors.textSecondary)),
                  ),
                ]),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('اختبار الوحدة ${unit.unitId}', style: context.type.title),
                              Text('${unit.titleAr} \u2066(${unit.titleEn})\u2069', style: context.type.caption),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.chip,
                            border: Border.all(color: context.colors.palette.outline, width: AppBorders.normal),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            AppIcon(AppIcons.hint, size: AppSizes.iconSm, color: scheme.onSurface),
                            const SizedBox(width: 4),
                            Text('بدون تلميحات', style: context.type.label),
                          ]),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SurfaceCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(children: [
                        Text('السؤال ${_index + 1} من $total', style: context.type.caption),
                        const SizedBox(height: AppSpacing.sm),
                        MathText(q.q,
                            key: ValueKey('quiz-q-$_index'),
                            style: type.title.copyWith(fontSize: (type.title.fontSize ?? 20) * 1.15),
                            textAlign: TextAlign.center),
                      ]),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (var i = 0; i < q.choices.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _QuizChoice(
                          key: ValueKey('quiz-choice-$i'),
                          text: q.choices[i],
                          selected: picked == i,
                          type: type,
                          onTap: () => setState(() => _answers = [..._answers]..[_index] = i),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xs),
                    Text('تقدر تغيّر جوابك قبل ما تضغط «التالي». النتيجة تطلع في الآخر.',
                        style: context.type.caption.copyWith(fontSize: 14), textAlign: TextAlign.center),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
                child: FilledButton(
                  onPressed: picked == null || _saving ? null : () => _next(unit),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppSizes.buttonHeight)),
                  child: Text(isLast ? 'شوف النتيجة' : 'التالي'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuizChoice extends StatelessWidget {
  const _QuizChoice({super.key, required this.text, required this.selected, required this.type, required this.onTap});

  final String text;
  final bool selected;
  final AppTypography type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: text,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.quick),
        constraints: const BoxConstraints(minHeight: 60),
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : scheme.surface,
          borderRadius: AppRadius.choice,
          border: Border.all(
            color: selected ? scheme.primary : context.colors.palette.outline,
            width: selected ? AppBorders.selected : AppBorders.normal,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: AppRadius.choice,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
              child: Row(children: [
                Expanded(child: MathText(text, style: type.title.copyWith(color: scheme.onSurface))),
                if (selected) AppIcon(AppIcons.correct, color: scheme.primary),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
