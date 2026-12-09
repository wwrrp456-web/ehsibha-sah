import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../maps/maps_screen.dart';

import '../../content/content_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/character.dart';
import '../../core/widgets/common.dart';
import '../../progress/progress_controller.dart';
import '../../progress/progression_rules.dart';
import '../lesson/lesson_navigation.dart';
import '../quiz/unit_test_screen.dart';
import '../shell/app_shell.dart';
import '../tricks/tricks_screen.dart';

/// خريطة الدروس: شرائح الوحدات، بطاقة الوحدة، وطريق متعرّج بمحطات الدروس.
class LessonMapScreen extends ConsumerStatefulWidget {
  const LessonMapScreen({super.key});

  @override
  ConsumerState<LessonMapScreen> createState() => _LessonMapScreenState();
}

class _LessonMapScreenState extends ConsumerState<LessonMapScreen> {
  final _scroll = ScrollController();
  String? _scrolledFor;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// ينزل للمحطة الحالية (أو اللي قبلها بشوي) أول ما تنفتح الوحدة.
  void _autoScroll(Unit unit, ProgressionRules rules) {
    final current = rules.currentLessonIn(unit);
    final key = '${unit.unitId}:${current?.id}';
    if (_scrolledFor == key) return;
    _scrolledFor = key;
    final index = current == null ? 0 : unit.lessons.indexOf(current);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final target = (_headerHeight + _LessonPath._rowHeight * (index - 1)).clamp(0.0, _scroll.position.maxScrollExtent);
      _scroll.jumpTo(index <= 1 ? 0 : target);
    });
  }

  static const _headerHeight = 300.0;

  @override
  Widget build(BuildContext context) {
    final rules = ref.watch(rulesProvider);
    if (rules == null) return const SizedBox.shrink();
    final selected = ref.watch(selectedUnitProvider) ?? _defaultUnitOf(rules);
    final unit = rules.content.unit(selected) ?? rules.content.units.first;
    _autoScroll(unit, rules);

    return SafeArea(
      bottom: false,
      child: ListView(
        controller: _scroll,
        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding, AppSpacing.md, AppSpacing.screenPadding, AppSpacing.sm),
            child: Row(children: [
              Expanded(child: Text('خريطة الدروس', style: context.type.headline.copyWith(fontSize: 28))),
              TextButton.icon(
                onPressed: () => openMaps(context, unitId: unit.unitId),
                icon: const AppIcon(AppIcons.map, size: AppSizes.iconSm),
                label: const Text('خرائطي'),
              ),
            ]),
          ),
          _UnitChips(rules: rules, selected: unit.unitId),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: _UnitHeader(unit: unit, rules: rules),
          ),
          _LessonPath(unit: unit, rules: rules),
          const Padding(
            padding: EdgeInsets.fromLTRB(AppSpacing.screenPadding, AppSpacing.lg, AppSpacing.screenPadding, 0),
            child: _TricksBanner(),
          ),
        ],
      ),
    );
  }
}

/// الوحدة اللي تنعرض أول: وحدة الخطوة الجاية.
int _defaultUnitOf(ProgressionRules rules) => switch (rules.nextStep()) {
      LessonStep(:final lesson) => lesson.unitId,
      UnitTestStep(:final unit) => unit.unitId,
      _ => rules.content.units.first.unitId,
    };

class _UnitChips extends ConsumerWidget {
  const _UnitChips({required this.rules, required this.selected});

  final ProgressionRules rules;
  final int selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
        itemCount: rules.content.units.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (context, i) {
          // آخر شريحة: «صندوق الحيل» (مفتوح دايماً).
          if (i == rules.content.units.length) return const _TricksChip();
          final u = rules.content.units[i];
          final status = rules.unitStatus(u.unitId);
          final isSel = u.unitId == selected;
          final locked = status == UnitStatus.locked;
          final fg = isSel ? scheme.onPrimary : (locked ? context.colors.textDisabled : scheme.onSurface);
          final Widget badge = switch (status) {
            UnitStatus.passed || UnitStatus.skipped => AppIcon(AppIcons.correct, size: 20, color: fg),
            UnitStatus.locked => AppIcon(AppIcons.lock, size: 18, color: fg),
            UnitStatus.inProgress => CircleAvatar(
                radius: 12,
                backgroundColor: isSel ? scheme.onPrimary.withValues(alpha: 0.25) : scheme.primaryContainer,
                child: Text('${u.unitId}', style: context.type.label.copyWith(color: fg)),
              ),
          };
          return Material(
            color: isSel ? scheme.primary : scheme.surface,
            shape: StadiumBorder(side: BorderSide(color: isSel ? scheme.primary : context.colors.palette.outline)),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => locked
                  ? showToast(context, Strings.locked)
                  : ref.read(selectedUnitProvider.notifier).select(u.unitId),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Row(children: [
                  badge,
                  const SizedBox(width: AppSpacing.xs),
                  Text(u.titleAr, style: context.type.label.copyWith(color: fg, fontSize: 15)),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// شريحة «صندوق الحيل» في آخر شرائح الوحدات.
class _TricksChip extends StatelessWidget {
  const _TricksChip();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.hintContainer,
      shape: StadiumBorder(side: BorderSide(color: context.colors.palette.outline)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => openTricks(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(children: [
            AppIcon(AppIcons.star, size: 20, color: c.onHintContainer),
            const SizedBox(width: AppSpacing.xs),
            Text('صندوق الحيل', style: context.type.label.copyWith(color: c.onHintContainer, fontSize: 15)),
          ]),
        ),
      ),
    );
  }
}

/// بطاقة «صندوق الحيل» تحت طريق الدروس.
class _TricksBanner extends StatelessWidget {
  const _TricksBanner();

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: AppRadius.card,
        onTap: () => openTricks(context),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(children: [
            const Character(CharacterKind.saffour, CharacterMood.encourage, size: AppSizes.characterSm),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('صندوق الحيل', style: type.titleSmall),
                const SizedBox(height: 2),
                Text('حيل سهلة تحفظ فيها جدول الضرب والقسمة', style: type.body),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _UnitHeader extends StatelessWidget {
  const _UnitHeader({required this.unit, required this.rules});

  final Unit unit;
  final ProgressionRules rules;

  @override
  Widget build(BuildContext context) {
    final done = rules.completedCountIn(unit);
    final total = unit.lessons.length;
    final type = context.type;
    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('الوحدة ${unit.unitId}', style: type.caption.copyWith(fontSize: 14)),
                Text(unit.titleAr, style: type.title),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(unit.titleEn, style: type.termEn),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 64,
            height: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: done / total,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                  ),
                ),
                Directionality(textDirection: TextDirection.ltr, child: Text('$done/$total', style: type.label)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// الطريق المتعرّج: المحطات تتبادل يمين/يسار، والخط بينها صلب للمفتوح ومنقّط للمقفل.
class _LessonPath extends ConsumerWidget {
  const _LessonPath({required this.unit, required this.rules});

  final Unit unit;
  final ProgressionRules rules;

  static const _rowHeight = 128.0;
  static const _station = AppSizes.lessonMapStation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessons = unit.lessons;
    final count = lessons.length + 1; // + اختبار الوحدة
    final scheme = Theme.of(context).colorScheme;
    final colors = context.colors;

    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      // المواقع بإحداثيات LTR (الرسام ما يتأثر بالاتجاه): تبدأ من اليمين.
      final xs = [for (var i = 0; i < count; i++) w * const [0.62, 0.78, 0.5, 0.26, 0.42][i % 5]];
      Offset center(int i) => Offset(xs[i], _rowHeight * i + _station / 2 + 8);
      final statuses = [for (final l in lessons) rules.lessonStatus(l.id)];
      final testUnlocked = rules.isUnitTestUnlocked(unit.unitId);
      final testPassed = rules.progress.isUnitTestPassed(unit.unitId);

      return SizedBox(
        height: _rowHeight * (count - 1) + _station + 40,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _PathPainter(
                  points: [for (var i = 0; i < count; i++) center(i)],
                  solidUntil: statuses.lastIndexWhere((s) => s != LessonStatus.locked),
                  color: scheme.primary,
                  lockedColor: colors.locked,
                ),
              ),
            ),
            for (var i = 0; i < lessons.length; i++)
              ..._lessonStation(context, ref, center(i), lessons[i], statuses[i], w),
            ..._testStation(context, ref, unit.unitId, center(lessons.length), testUnlocked, testPassed, w),
          ],
        ),
      );
    });
  }

  List<Widget> _lessonStation(
      BuildContext context, WidgetRef ref, Offset c, Lesson lesson, LessonStatus status, double width) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.colors;
    final type = context.type;
    final isCurrent = status == LessonStatus.current;
    final locked = status == LessonStatus.locked;
    final labelOnLeft = c.dx > width / 2;

    final Widget circle = switch (status) {
      LessonStatus.completed => _circle(scheme.primary, AppIcon(AppIcons.correct, size: 32, color: scheme.onPrimary)),
      LessonStatus.current => Container(
          width: _station + 24,
          height: _station + 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: colors.accent.withValues(alpha: 0.2)),
          child: Container(
            width: _station,
            height: _station,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.surface,
              border: Border.all(color: scheme.primary, width: 6),
            ),
            child: Center(child: AppIcon(AppIcons.lesson, size: 30, color: scheme.primary)),
          ),
        ),
      LessonStatus.unlocked => Container(
          width: _station,
          height: _station,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.surface,
            border: Border.all(color: scheme.primary, width: 3),
          ),
          child: Center(child: AppIcon(AppIcons.lesson, size: 28, color: scheme.primary)),
        ),
      LessonStatus.locked => _circle(colors.locked.withValues(alpha: 0.5), AppIcon(AppIcons.lock, size: 26, color: colors.textSecondary)),
    };
    final size = isCurrent ? _station + 24 : _station;
    final labelWidth = width * 0.38;
    final label = SizedBox(
      width: labelWidth,
      child: Column(
        // النص يلاصق المحطة: لو التسمية على يسار المحطة نحاذيها يمين (start في RTL).
        crossAxisAlignment: labelOnLeft ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(lesson.titleAr,
              textAlign: labelOnLeft ? TextAlign.start : TextAlign.end,
              style: type.titleSmall.copyWith(
                color: isCurrent ? scheme.primary : (locked ? colors.textSecondary : null),
                fontWeight: locked ? FontWeight.w400 : null,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
          if (isCurrent) Text('ابدأ من هنا', style: type.label.copyWith(color: scheme.primary)),
        ],
      ),
    );

    return [
      Positioned(
        left: c.dx - size / 2,
        top: c.dy - size / 2,
        child: Semantics(
          button: true,
          label: '${lesson.titleAr}${locked ? '، مقفل' : status == LessonStatus.completed ? '، مكتمل' : ''}',
          child: GestureDetector(
            onTap: () => openLesson(context, ref, lesson),
            child: circle,
          ),
        ),
      ),
      Positioned(
        left: labelOnLeft ? c.dx - size / 2 - labelWidth - AppSpacing.sm : c.dx + size / 2 + AppSpacing.sm,
        top: c.dy - 22,
        child: GestureDetector(onTap: () => openLesson(context, ref, lesson), child: label),
      ),
      if (isCurrent)
        Positioned(
          left: labelOnLeft ? c.dx + size / 2 + 4 : c.dx - size / 2 - 84,
          top: c.dy - 50,
          child: const ExcludeSemantics(child: Character(CharacterKind.saffour, CharacterMood.welcome, size: 80)),
        ),
    ];
  }

  List<Widget> _testStation(
      BuildContext context, WidgetRef ref, int unitId, Offset c, bool unlocked, bool passed, double width) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.colors;
    final Widget circle = passed
        ? _circle(colors.achievement, AppIcon(AppIcons.star, size: 32, color: colors.onAchievement))
        : unlocked
            ? _circle(scheme.primaryContainer, AppIcon(AppIcons.quiz, size: 32, color: scheme.primary))
            : _circle(colors.locked.withValues(alpha: 0.5), AppIcon(AppIcons.quiz, size: 30, color: colors.textSecondary));
    final labelOnLeft = c.dx > width / 2;
    return [
      Positioned(
        left: c.dx - _station / 2,
        top: c.dy - _station / 2,
        child: Semantics(
          button: true,
          label: 'اختبار الوحدة',
          child: GestureDetector(
            onTap: () => openUnitTest(context, ref, unitId),
            child: circle,
          ),
        ),
      ),
      Positioned(
        left: labelOnLeft ? c.dx - _station / 2 - width * 0.38 - AppSpacing.sm : c.dx + _station / 2 + AppSpacing.sm,
        top: c.dy - 12,
        child: SizedBox(
          width: width * 0.38,
          child: Text('اختبار الوحدة',
              textAlign: labelOnLeft ? TextAlign.start : TextAlign.end,
              style: context.type.titleSmall.copyWith(color: unlocked ? null : colors.textSecondary)),
        ),
      ),
    ];
  }

  static Widget _circle(Color bg, Widget child) => Container(
        width: _station,
        height: _station,
        decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
        child: Center(child: child),
      );
}

class _PathPainter extends CustomPainter {
  _PathPainter({required this.points, required this.solidUntil, required this.color, required this.lockedColor});

  final List<Offset> points;

  /// آخر محطة مفتوحة: الخط صلب لين هنا، وبعدها منقّط.
  final int solidUntil;
  final Color color;
  final Color lockedColor;

  @override
  void paint(Canvas canvas, Size size) {
    final solid = Paint()
      ..color = color
      ..strokeWidth = 12
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final dots = Paint()..color = lockedColor;
    for (var i = 0; i < points.length - 1; i++) {
      final a = points[i], b = points[i + 1];
      final mid = (a.dy + b.dy) / 2;
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx, mid, b.dx, mid, b.dx, b.dy);
      if (i < solidUntil) {
        canvas.drawPath(path, solid);
      } else {
        for (final m in path.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 22) {
            canvas.drawCircle(m.getTangentForOffset(d)!.position, 5, dots);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.solidUntil != solidUntil || old.color != color || old.points.length != points.length;
}
