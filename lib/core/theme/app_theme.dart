// الثيم الفاتح والداكن، مبني بالكامل من AppTokens.
//
// الاستخدام في الشاشات:
//   context.colors.achievement        ← لون من الهوية (الإنجاز، الخطأ، التلميح...)
//   context.colors.interactive.handle ← ألوان الرسوم التفاعلية
//   context.type.lessonBody           ← نمط خط من سلّم الهوية
//   context.lessonType(scale).lessonBody ← نفس الشي مع «حجم خط الشرح»
import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

/// ألوان الهوية اللي ما لها مكان في ColorScheme (الإنجاز، الخطأ، التلميح،
/// المقفل، والرسوم التفاعلية). العنبري (achievement) **للإنجاز فقط**.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({required this.palette, required this.interactive});

  final TokenPalette palette;
  final TokenInteractivePalette interactive;

  static const light = AppColors(palette: AppTokens.light, interactive: AppTokens.interactiveLight);
  static const dark = AppColors(palette: AppTokens.dark, interactive: AppTokens.interactiveDark);

  Color get accent => palette.accent;
  Color get textSecondary => palette.textSecondary;
  Color get textDisabled => palette.textDisabled;
  Color get achievement => palette.achievement;
  Color get achievementStrong => palette.achievementStrong;
  Color get onAchievement => palette.onAchievement;
  Color get achievementContainer => palette.achievementContainer;
  Color get onAchievementContainer => palette.onAchievementContainer;
  Color get wrong => palette.wrong;
  Color get onWrong => palette.onWrong;
  Color get wrongContainer => palette.wrongContainer;
  Color get onWrongContainer => palette.onWrongContainer;
  Color get hintContainer => palette.hintContainer;
  Color get onHintContainer => palette.onHintContainer;
  Color get locked => palette.locked;
  Color get shadow => palette.shadow;

  @override
  AppColors copyWith({TokenPalette? palette, TokenInteractivePalette? interactive}) =>
      AppColors(palette: palette ?? this.palette, interactive: interactive ?? this.interactive);

  // الهوية فيها وضعين بس، فالتبديل بينهم مباشر (ما نحتاج تدرّج لون بلون).
  @override
  AppColors lerp(AppColors? other, double t) => t < 0.5 ? this : (other ?? this);
}

/// سلّم الخط كامل بأسماء الهوية، ملوّن حسب الوضع.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography(this._styles);

  final Map<TypeToken, TextStyle> _styles;

  factory AppTypography.forPalette(TokenPalette p) => AppTypography({
        for (final t in TypeToken.values)
          t: textStyleFor(t, t == TypeToken.caption || t == TypeToken.termEn ? p.textSecondary : p.text),
      });

  TextStyle of(TypeToken t) => _styles[t]!;
  TextStyle get display => of(TypeToken.display);
  TextStyle get headline => of(TypeToken.headline);
  TextStyle get title => of(TypeToken.title);
  TextStyle get titleSmall => of(TypeToken.titleSmall);
  TextStyle get lessonBody => of(TypeToken.lessonBody);
  TextStyle get body => of(TypeToken.body);
  TextStyle get label => of(TypeToken.label);
  TextStyle get button => of(TypeToken.button);
  TextStyle get caption => of(TypeToken.caption);

  /// المصطلح الإنجليزي داخل بطاقة المصطلح. اعرضه داخل Directionality(ltr).
  TextStyle get termEn => of(TypeToken.termEn);

  /// نسخة بحجم خط الشرح: تكبّر lessonBody وtitle بس (حسب tokens.json).
  AppTypography withLessonScale(LessonTextScale scale) {
    if (scale == LessonTextScale.normal) return this;
    return AppTypography({
      ..._styles,
      TypeToken.lessonBody: lessonBody.copyWith(fontSize: TypeToken.lessonBody.size * scale.factor),
      TypeToken.title: title.copyWith(fontSize: TypeToken.title.size * scale.factor),
    });
  }

  @override
  AppTypography copyWith() => this;

  @override
  AppTypography lerp(AppTypography? other, double t) => t < 0.5 ? this : (other ?? this);
}

/// نمط خط واحد من السلّم. ممنوع letterSpacing مع العربي.
TextStyle textStyleFor(TypeToken t, Color color) => TextStyle(
      fontFamily: AppTokens.fontFamily,
      fontFamilyFallback: AppTokens.fontFamilyFallback,
      fontSize: t.size,
      height: t.lineHeight,
      fontWeight: t.weight,
      letterSpacing: 0,
      color: color,
    );

extension AppThemeContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  AppTypography get type => Theme.of(this).extension<AppTypography>()!;
  AppTypography lessonType(LessonTextScale scale) => type.withLessonScale(scale);
}

abstract final class AppTheme {
  static ThemeData light() => build(Brightness.light);
  static ThemeData dark() => build(Brightness.dark);

  static ThemeData build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final p = isDark ? AppTokens.dark : AppTokens.light;
    final colors = isDark ? AppColors.dark : AppColors.light;
    final typography = AppTypography.forPalette(p);

    // outline في Material 3 هو الحد الأقوى (أزرار outlined)، وoutlineVariant
    // للفواصل والحدود الهادية. لذلك: outline ← outlineStrong، وoutlineVariant ← outline.
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.primaryContainer,
      onPrimaryContainer: p.onPrimaryContainer,
      secondary: p.accent,
      onSecondary: isDark ? p.onPrimary : AppTokens.brandInk,
      secondaryContainer: p.primaryContainer,
      onSecondaryContainer: p.onPrimaryContainer,
      // العنبري مو هنا عمداً: ما نبي أي ودجت Material تلوّن نفسها بالإنجاز تلقائياً.
      tertiary: p.accent,
      onTertiary: isDark ? p.onPrimary : AppTokens.brandInk,
      error: p.wrong,
      onError: p.onWrong,
      errorContainer: p.wrongContainer,
      onErrorContainer: p.onWrongContainer,
      surface: p.surface,
      onSurface: p.text,
      onSurfaceVariant: p.textSecondary,
      surfaceDim: p.background,
      surfaceBright: p.surface,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.surface,
      surfaceContainer: p.surfaceVariant,
      surfaceContainerHigh: p.surfaceVariant,
      surfaceContainerHighest: p.surfaceVariant,
      outline: p.outlineStrong,
      outlineVariant: p.outline,
      shadow: p.shadow,
      scrim: p.scrim,
      inverseSurface: p.text,
      onInverseSurface: p.background,
      inversePrimary: isDark ? AppTokens.light.primary : AppTokens.dark.primary,
      surfaceTint: Colors.transparent,
    );

    final textTheme = TextTheme(
      displaySmall: typography.display,
      headlineSmall: typography.headline,
      titleLarge: typography.title,
      titleMedium: typography.titleSmall,
      titleSmall: typography.titleSmall,
      bodyLarge: typography.body,
      bodyMedium: typography.body,
      bodySmall: typography.caption,
      labelLarge: typography.label,
      labelMedium: typography.label,
      labelSmall: typography.caption,
    );

    final buttonShape = WidgetStatePropertyAll<OutlinedBorder>(
      const RoundedRectangleBorder(borderRadius: AppRadius.button),
    );
    const buttonSize = WidgetStatePropertyAll(Size(AppSizes.touchTarget, AppSizes.buttonHeight));
    final buttonText = WidgetStatePropertyAll(typography.button);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppTokens.fontFamily,
      fontFamilyFallback: AppTokens.fontFamilyFallback,
      textTheme: textTheme,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      dividerColor: p.outline,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: [colors, typography],
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: typography.titleSmall,
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: p.shadow,
        elevation: isDark ? 0 : 1,
        margin: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: buttonText,
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpacing.lg)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: buttonText,
          side: WidgetStatePropertyAll(BorderSide(color: p.outlineStrong, width: AppBorders.normal)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpacing.lg)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(AppSizes.touchTarget, AppSizes.touchTarget)),
          shape: buttonShape,
          textStyle: WidgetStatePropertyAll(typography.label),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: p.outline, width: AppBorders.hairline),
        backgroundColor: p.surface,
        selectedColor: p.primaryContainer,
        labelStyle: typography.label,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        border: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(color: p.outline, width: AppBorders.normal),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(color: p.outline, width: AppBorders.normal),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(color: p.primary, width: AppBorders.focus),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: AppSizes.navBarHeight,
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => typography.label.copyWith(
            color: s.contains(WidgetState.selected) ? p.primary : p.textSecondary,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: AppSizes.icon,
            color: s.contains(WidgetState.selected) ? p.primary : p.textSecondary,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: p.scrim,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheet),
        showDragHandle: true,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
        titleTextStyle: typography.title,
        contentTextStyle: typography.body,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.text,
        contentTextStyle: typography.body.copyWith(color: p.background),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.input),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.primary,
        linearTrackColor: p.surfaceVariant,
        linearMinHeight: AppSizes.progressBar,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.full)),
      ),
      dividerTheme: DividerThemeData(color: p.outline, thickness: AppBorders.hairline, space: 1),
      iconTheme: IconThemeData(color: p.text, size: AppSizes.icon),
      listTileTheme: ListTileThemeData(
        iconColor: p.textSecondary,
        textColor: p.text,
        titleTextStyle: typography.body,
        subtitleTextStyle: typography.caption,
        minVerticalPadding: AppSpacing.sm,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.onPrimary : p.outlineStrong,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.primary : p.surfaceVariant,
        ),
      ),
    );
  }
}
