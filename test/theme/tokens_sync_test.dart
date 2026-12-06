// يتأكد إن القيم في lib/core/theme/app_tokens.dart تطابق المرجع المعتمد
// design/identity/tokens.json. لو تغيّرت الهوية ونسينا الكود، هذا الاختبار يفشل.
import 'dart:convert';
import 'dart:io';

import 'package:ehsibha_sah/core/theme/app_theme.dart';
import 'package:ehsibha_sah/core/theme/app_tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// "#RRGGBB" أو "#RRGGBBAA" ← Color.
Color hex(String s) {
  final h = s.substring(1);
  if (h.length == 6) return Color(int.parse('FF$h', radix: 16));
  return Color(int.parse(h.substring(6) + h.substring(0, 6), radix: 16));
}

void main() {
  final tokens = jsonDecode(File('design/identity/tokens.json').readAsStringSync()) as Map<String, dynamic>;
  final color = tokens['color'] as Map<String, dynamic>;

  void comparePalette(Map<String, dynamic> json, Map<String, Color> code, String name) {
    final keys = json.keys.where((k) => !k.startsWith(r'$'));
    expect(code.keys.toSet(), keys.toSet(), reason: '$name: نفس الأسماء');
    for (final k in keys) {
      expect(code[k], hex(json[k] as String), reason: '$name.$k');
    }
  }

  test('ألوان الفاتح والداكن', () {
    comparePalette(color['light'] as Map<String, dynamic>, AppTokens.light.toMap(), 'light');
    comparePalette(color['dark'] as Map<String, dynamic>, AppTokens.dark.toMap(), 'dark');
  });

  test('ألوان الرسوم التفاعلية', () {
    final inter = color['interactive'] as Map<String, dynamic>;
    comparePalette(inter['light'] as Map<String, dynamic>, AppTokens.interactiveLight.toMap(), 'interactive.light');
    comparePalette(inter['dark'] as Map<String, dynamic>, AppTokens.interactiveDark.toMap(), 'interactive.dark');
  });

  test('سلّم الخط وحجم خط الشرح', () {
    final typo = tokens['typography'] as Map<String, dynamic>;
    expect(typo['fontFamily'], 'Readex Pro');
    final scale = typo['scale'] as Map<String, dynamic>;
    expect(TypeToken.values.map((t) => t.name).toSet(), scale.keys.toSet());
    for (final t in TypeToken.values) {
      final j = scale[t.name] as Map<String, dynamic>;
      expect(t.size, (j['size'] as num).toDouble(), reason: t.name);
      expect(t.lineHeight, (j['lineHeight'] as num).toDouble(), reason: t.name);
      expect(t.weight.value, j['weight'], reason: t.name);
    }
    final lts = typo['lessonTextScale'] as Map<String, dynamic>;
    expect(LessonTextScale.small.factor, lts['small']);
    expect(LessonTextScale.normal.factor, lts['default']);
    expect(LessonTextScale.large.factor, lts['large']);
    expect(LessonTextScale.xlarge.factor, lts['xlarge']);
  });

  test('المسافات والزوايا والأحجام والمدد', () {
    final sp = tokens['spacing'] as Map<String, dynamic>;
    expect([AppSpacing.xxs, AppSpacing.xs, AppSpacing.sm, AppSpacing.md, AppSpacing.lg, AppSpacing.xl, AppSpacing.xxl],
        [sp['xxs'], sp['xs'], sp['sm'], sp['md'], sp['lg'], sp['xl'], sp['xxl']]);
    expect([AppSpacing.screenPadding, AppSpacing.cardPadding, AppSpacing.listGap],
        [sp['screenPadding'], sp['cardPadding'], sp['listGap']]);
    final r = tokens['radius'] as Map<String, dynamic>;
    expect([AppRadius.xs, AppRadius.sm, AppRadius.md, AppRadius.lg, AppRadius.xl, AppRadius.full],
        [r['xs'], r['sm'], r['md'], r['lg'], r['xl'], r['full']]);
    final size = tokens['size'] as Map<String, dynamic>;
    expect(AppSizes.buttonHeight, size['buttonHeight']);
    expect(AppSizes.touchTarget, size['touchTarget']);
    expect(AppSizes.navBarHeight, size['navBarHeight']);
    expect(AppSizes.lessonMapStation, size['lessonMapStation']);
    final d = (tokens['motion'] as Map<String, dynamic>)['duration'] as Map<String, dynamic>;
    expect(AppMotion.quick.inMilliseconds, d['quick']);
    expect(AppMotion.standard.inMilliseconds, d['standard']);
    expect(AppMotion.emphasized.inMilliseconds, d['emphasized']);
    expect(AppMotion.page.inMilliseconds, d['page']);
    expect(AppMotion.celebrate.inMilliseconds, d['celebrate']);
    expect(AppMotion.celebrateBig.inMilliseconds, d['celebrateBig']);
  });

  group('الثيم', () {
    for (final b in Brightness.values) {
      test('${b.name}: الخط والألوان والامتدادات', () {
        final theme = AppTheme.build(b);
        final p = b == Brightness.dark ? AppTokens.dark : AppTokens.light;
        expect(theme.brightness, b);
        expect(theme.colorScheme.primary, p.primary);
        expect(theme.scaffoldBackgroundColor, p.background);
        expect(theme.textTheme.bodyLarge!.fontFamily, 'ReadexPro');
        expect(theme.textTheme.bodyLarge!.letterSpacing, 0);
        final colors = theme.extension<AppColors>()!;
        expect(colors.achievement, p.achievement);
        expect(colors.locked, p.locked);
        // العنبري ممنوع في ColorScheme (يظهر بس في لحظات الإنجاز).
        final scheme = theme.colorScheme;
        for (final c in [scheme.primary, scheme.secondary, scheme.tertiary, scheme.error]) {
          expect(c, isNot(p.achievement));
        }
      });
    }

    test('حجم خط الشرح يكبّر lessonBody وtitle بس', () {
      final type = AppTheme.light().extension<AppTypography>()!;
      final big = type.withLessonScale(LessonTextScale.xlarge);
      expect(big.lessonBody.fontSize, closeTo(18 * 1.3, 0.001));
      expect(big.title.fontSize, closeTo(20 * 1.3, 0.001));
      expect(big.body.fontSize, 16);
      expect(big.button.fontSize, 17);
    });
  });
}
