// lib/theme/app_tokens.dart  — مبني من design/identity/tokens.json
import 'package:flutter/material.dart';

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({required this.achievement, required this.onAchievement,
    required this.achievementContainer, required this.onAchievementContainer,
    required this.wrong, required this.wrongContainer, required this.onWrongContainer,
    required this.hintContainer, required this.accent, required this.locked});
  final Color achievement, onAchievement, achievementContainer, onAchievementContainer,
      wrong, wrongContainer, onWrongContainer, hintContainer, accent, locked;

  static const light = AppColors(
    achievement: Color(0xFFFFB020), onAchievement: Color(0xFF0F3D3A),
    achievementContainer: Color(0xFFFFF3D9), onAchievementContainer: Color(0xFF6B4500),
    wrong: Color(0xFFC2413B), wrongContainer: Color(0xFFFDEDEB), onWrongContainer: Color(0xFF9E302B),
    hintContainer: Color(0xFFE8F6F3), accent: Color(0xFF25A398), locked: Color(0xFFB7CBC7));
  static const dark = AppColors(
    achievement: Color(0xFFFFC24D), onAchievement: Color(0xFF0E1E1D),
    achievementContainer: Color(0xFF3A2A0C), onAchievementContainer: Color(0xFFFFD27A),
    wrong: Color(0xFFFF8F87), wrongContainer: Color(0xFF3D1E1C), onWrongContainer: Color(0xFFFFB1AB),
    hintContainer: Color(0xFF1C3936), accent: Color(0xFF5FD3C6), locked: Color(0xFF3A5753));
  // copyWith / lerp: مولّدة بالشكل المعتاد
  @override AppColors copyWith() => this;
  @override AppColors lerp(AppColors? o, double t) => t < .5 ? this : (o ?? this);
}

abstract final class AppMotion {
  static const quick = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 250);
  static const emphasized = Duration(milliseconds: 400);
  static const page = Duration(milliseconds: 320);
  static const celebrate = Duration(milliseconds: 1200);
  static const easeStandard = Easing.standard;            // Cubic(0.2, 0, 0, 1)
  static const easeIn = Easing.emphasizedDecelerate;       // دخول عنصر
  static const easeOut = Easing.emphasizedAccelerate;      // خروج عنصر
  static const pop = Curves.easeOutBack;                   // علامة الصح والشارات
  /// احترم «تقليل الحركة» في الجوال
  static Duration of(BuildContext c, Duration d) =>
      MediaQuery.disableAnimationsOf(c) ? quick : d;
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme(brightness: b,
    primary: dark ? const Color(0xFF5FD3C6) : const Color(0xFF167A71),
    onPrimary: dark ? const Color(0xFF0E1E1D) : Colors.white,
    primaryContainer: dark ? const Color(0xFF1C3936) : const Color(0xFFE8F6F3),
    onPrimaryContainer: dark ? const Color(0xFFCFF2EC) : const Color(0xFF0F3D3A),
    secondary: dark ? const Color(0xFF5FD3C6) : const Color(0xFF25A398),
    onSecondary: const Color(0xFF0E1E1D),
    error: dark ? const Color(0xFFFF8F87) : const Color(0xFFC2413B),
    onError: dark ? const Color(0xFF0E1E1D) : Colors.white,
    surface: dark ? const Color(0xFF152B29) : Colors.white,
    onSurface: dark ? const Color(0xFFE6F4F1) : const Color(0xFF0F3D3A),
    onSurfaceVariant: dark ? const Color(0xFF9DBDB8) : const Color(0xFF4A6764),
    outline: dark ? const Color(0xFF2C4D4A) : const Color(0xFFCFE1DD));
  return ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'ReadexPro',
    scaffoldBackgroundColor: dark ? const Color(0xFF0E1E1D) : const Color(0xFFF6FAF9),
    extensions: [dark ? AppColors.dark : AppColors.light]);
}
