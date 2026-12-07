// القيم الخام من design/identity/tokens.json (v1.0.0، معتمدة 2026-12-06).
//
// هذا الملف هو المكان الوحيد في الكود اللي فيه أرقام الهوية. لا تكتب لون أو
// مسافة أو مدة مباشرة في الشاشات: استخدم Theme.of(context) والـ extensions،
// أو الثوابت هنا. اختبار test/theme/tokens_sync_test.dart يتأكد إن القيم هنا
// تطابق tokens.json، فلو تغيّرت الهوية عدّل الاثنين.
import 'package:material_ui/material_ui.dart';

/// ألوان وضع واحد (فاتح أو داكن) — `color.light` / `color.dark`.
@immutable
class TokenPalette {
  const TokenPalette({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.accent,
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.outline,
    required this.outlineStrong,
    required this.text,
    required this.textSecondary,
    required this.textDisabled,
    required this.achievement,
    required this.achievementStrong,
    required this.onAchievement,
    required this.achievementContainer,
    required this.onAchievementContainer,
    required this.wrong,
    required this.onWrong,
    required this.wrongContainer,
    required this.onWrongContainer,
    required this.hintContainer,
    required this.onHintContainer,
    required this.locked,
    required this.scrim,
    required this.shadow,
  });

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color accent;
  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color outline;
  final Color outlineStrong;
  final Color text;
  final Color textSecondary;
  final Color textDisabled;
  final Color achievement;

  /// عنبري أغمق لعلامة ✓ وحد الخيار الصحيح فوق achievementContainer (تباين 3:1 أو أعلى).
  final Color achievementStrong;
  final Color onAchievement;
  final Color achievementContainer;
  final Color onAchievementContainer;
  final Color wrong;
  final Color onWrong;
  final Color wrongContainer;
  final Color onWrongContainer;
  final Color hintContainer;
  final Color onHintContainer;
  final Color locked;
  final Color scrim;
  final Color shadow;

  /// للاختبارات: الاسم كما في tokens.json ← اللون.
  Map<String, Color> toMap() => {
        'primary': primary,
        'onPrimary': onPrimary,
        'primaryContainer': primaryContainer,
        'onPrimaryContainer': onPrimaryContainer,
        'accent': accent,
        'background': background,
        'surface': surface,
        'surfaceVariant': surfaceVariant,
        'outline': outline,
        'outlineStrong': outlineStrong,
        'text': text,
        'textSecondary': textSecondary,
        'textDisabled': textDisabled,
        'achievement': achievement,
        'achievementStrong': achievementStrong,
        'onAchievement': onAchievement,
        'achievementContainer': achievementContainer,
        'onAchievementContainer': onAchievementContainer,
        'wrong': wrong,
        'onWrong': onWrong,
        'wrongContainer': wrongContainer,
        'onWrongContainer': onWrongContainer,
        'hintContainer': hintContainer,
        'onHintContainer': onHintContainer,
        'locked': locked,
        'scrim': scrim,
        'shadow': shadow,
      };
}

/// ألوان الرسوم التفاعلية (CustomPainter) — `color.interactive`.
@immutable
class TokenInteractivePalette {
  const TokenInteractivePalette({
    required this.canvas,
    required this.grid,
    required this.axis,
    required this.shapeFill,
    required this.shapeStroke,
    required this.secondaryFill,
    required this.secondaryStroke,
    required this.handle,
    required this.handleRing,
    required this.highlight,
    required this.label,
  });

  final Color canvas;
  final Color grid;
  final Color axis;
  final Color shapeFill;
  final Color shapeStroke;
  final Color secondaryFill;
  final Color secondaryStroke;
  final Color handle;
  final Color handleRing;
  final Color highlight;
  final Color label;

  Map<String, Color> toMap() => {
        'canvas': canvas,
        'grid': grid,
        'axis': axis,
        'shapeFill': shapeFill,
        'shapeStroke': shapeStroke,
        'secondaryFill': secondaryFill,
        'secondaryStroke': secondaryStroke,
        'handle': handle,
        'handleRing': handleRing,
        'highlight': highlight,
        'label': label,
      };
}

// ملاحظة: tokens.json يكتب الشفافية بصيغة #RRGGBBAA، وFlutter يكتبها 0xAARRGGBB.
abstract final class AppTokens {
  // --- color.brand: للشعار والرسوم فقط، مو للنصوص والأزرار ---
  static const brandTeal = Color(0xFF25A398);
  static const brandTealLight = Color(0xFF2DB5A9);
  static const brandTealDeep = Color(0xFF1B8178);
  static const brandTealNight = Color(0xFF5FD3C6);
  static const brandAmber = Color(0xFFFFB020);
  static const brandInk = Color(0xFF0F3D3A);
  static const brandMint = Color(0xFFE8F6F3);

  static const light = TokenPalette(
    primary: Color(0xFF167A71),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE8F6F3),
    onPrimaryContainer: Color(0xFF0F3D3A),
    accent: Color(0xFF25A398),
    background: Color(0xFFF6FAF9),
    surface: Color(0xFFFFFFFF),
    surfaceVariant: Color(0xFFEEF5F3),
    outline: Color(0xFFCFE1DD),
    outlineStrong: Color(0xFF9DBDB8),
    text: Color(0xFF0F3D3A),
    textSecondary: Color(0xFF4A6764),
    textDisabled: Color(0xFF8AA5A1),
    achievement: Color(0xFFFFB020),
    achievementStrong: Color(0xFFB06F00),
    onAchievement: Color(0xFF0F3D3A),
    achievementContainer: Color(0xFFFFF3D9),
    onAchievementContainer: Color(0xFF6B4500),
    wrong: Color(0xFFC2413B),
    onWrong: Color(0xFFFFFFFF),
    wrongContainer: Color(0xFFFDEDEB),
    onWrongContainer: Color(0xFF9E302B),
    hintContainer: Color(0xFFE8F6F3),
    onHintContainer: Color(0xFF0F3D3A),
    locked: Color(0xFFB7CBC7),
    scrim: Color(0x660F3D3A),
    shadow: Color(0x140F3D3A),
  );

  static const dark = TokenPalette(
    primary: Color(0xFF5FD3C6),
    onPrimary: Color(0xFF0E1E1D),
    primaryContainer: Color(0xFF1C3936),
    onPrimaryContainer: Color(0xFFCFF2EC),
    accent: Color(0xFF5FD3C6),
    background: Color(0xFF0E1E1D),
    surface: Color(0xFF152B29),
    surfaceVariant: Color(0xFF1C3936),
    outline: Color(0xFF2C4D4A),
    outlineStrong: Color(0xFF4C726E),
    text: Color(0xFFE6F4F1),
    textSecondary: Color(0xFF9DBDB8),
    textDisabled: Color(0xFF5E7F7A),
    achievement: Color(0xFFFFC24D),
    achievementStrong: Color(0xFFFFC24D),
    onAchievement: Color(0xFF0E1E1D),
    achievementContainer: Color(0xFF3A2A0C),
    onAchievementContainer: Color(0xFFFFD27A),
    wrong: Color(0xFFFF8F87),
    onWrong: Color(0xFF0E1E1D),
    wrongContainer: Color(0xFF3D1E1C),
    onWrongContainer: Color(0xFFFFB1AB),
    hintContainer: Color(0xFF1C3936),
    onHintContainer: Color(0xFFCFF2EC),
    locked: Color(0xFF3A5753),
    scrim: Color(0x99000000),
    shadow: Color(0x33000000),
  );

  static const interactiveLight = TokenInteractivePalette(
    canvas: Color(0xFFFFFFFF),
    grid: Color(0xFFE2EEEB),
    axis: Color(0xFF0F3D3A),
    shapeFill: Color(0x3325A398),
    shapeStroke: Color(0xFF167A71),
    secondaryFill: Color(0x224A6764),
    secondaryStroke: Color(0xFF4A6764),
    handle: Color(0xFF167A71),
    handleRing: Color(0x4025A398),
    highlight: Color(0xFFFFB020),
    label: Color(0xFF0F3D3A),
  );

  static const interactiveDark = TokenInteractivePalette(
    canvas: Color(0xFF152B29),
    grid: Color(0xFF22403D),
    axis: Color(0xFFE6F4F1),
    shapeFill: Color(0x335FD3C6),
    shapeStroke: Color(0xFF5FD3C6),
    secondaryFill: Color(0x229DBDB8),
    secondaryStroke: Color(0xFF9DBDB8),
    handle: Color(0xFF5FD3C6),
    handleRing: Color(0x405FD3C6),
    highlight: Color(0xFFFFC24D),
    label: Color(0xFFE6F4F1),
  );

  // --- typography ---
  /// اسم العائلة كما في pubspec.yaml (الملفات في assets/fonts/).
  static const fontFamily = 'ReadexPro';
  static const fontFamilyFallback = <String>['Noto Sans Arabic', 'sans-serif'];
}

/// سلّم الخط — `typography.scale`. الحجم sp، والارتفاع نسبة.
enum TypeToken {
  display(32, 1.3, FontWeight.w700),
  headline(24, 1.4, FontWeight.w700),
  title(20, 1.45, FontWeight.w600),
  titleSmall(16, 1.5, FontWeight.w600),
  lessonBody(18, 1.75, FontWeight.w400),
  body(16, 1.65, FontWeight.w400),
  label(14, 1.4, FontWeight.w500),
  button(17, 1.3, FontWeight.w600),
  caption(12, 1.5, FontWeight.w400),
  termEn(14, 1.4, FontWeight.w400);

  const TypeToken(this.size, this.lineHeight, this.weight);
  final double size;
  final double lineHeight;
  final FontWeight weight;
}

/// إعداد «حجم خط الشرح» — `typography.lessonTextScale`.
/// يطبّق على lessonBody وtitle داخل الدرس والتمارين فقط.
enum LessonTextScale {
  small(0.9),
  normal(1.0),
  large(1.15),
  xlarge(1.3);

  const LessonTextScale(this.factor);
  final double factor;
}

/// `spacing` — شبكة 4dp.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double screenPadding = 20;
  static const double cardPadding = 16;
  static const double listGap = 12;
}

/// `radius` — الاستخدام: chip=full، button=md، input=sm، card=lg، choice=md، sheet=xl.
abstract final class AppRadius {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double full = 999;

  static const button = BorderRadius.all(Radius.circular(md));
  static const input = BorderRadius.all(Radius.circular(sm));
  static const card = BorderRadius.all(Radius.circular(lg));
  static const choice = BorderRadius.all(Radius.circular(md));
  static const chip = BorderRadius.all(Radius.circular(full));
  static const sheet = BorderRadius.vertical(top: Radius.circular(xl));
}

/// `size`.
abstract final class AppSizes {
  static const double touchTarget = 48;
  static const double buttonHeight = 56;
  static const double buttonHeightSmall = 44;
  static const double iconSm = 20;
  static const double icon = 24;
  static const double iconLg = 32;
  static const double navBarHeight = 72;
  static const double characterSm = 64;
  static const double characterMd = 120;
  static const double characterLg = 200;
  static const double lessonMapStation = 64;
  static const double progressBar = 8;
}

/// `border`.
abstract final class AppBorders {
  static const double hairline = 1;
  static const double normal = 1.5;
  static const double focus = 2;
  static const double selected = 2.5;
}

/// `motion` — المدد والمنحنيات. كل الحركات تحترم «تقليل الحركة» عبر [of].
abstract final class AppMotion {
  static const instant = Duration(milliseconds: 90);
  static const quick = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 250);
  static const emphasized = Duration(milliseconds: 400);
  static const page = Duration(milliseconds: 320);
  static const storySwipe = Duration(milliseconds: 280);
  static const countUp = Duration(milliseconds: 700);
  static const celebrate = Duration(milliseconds: 1200);
  static const celebrateBig = Duration(milliseconds: 1800);
  static const characterIdleBlink = Duration(milliseconds: 4000);

  static const easeStandard = Easing.standard; // Cubic(0.2, 0, 0, 1)
  static const easeDecelerate = Easing.emphasizedDecelerate; // عنصر يدخل
  static const easeAccelerate = Easing.emphasizedAccelerate; // عنصر يطلع
  static const pop = Curves.easeOutBack; // علامة الصح والشارات
  static const linear = Curves.linear;

  /// `motion.spring`
  static const springGentle = SpringDescription(mass: 1, stiffness: 220, damping: 22);
  static const springBouncy = SpringDescription(mass: 1, stiffness: 380, damping: 14);

  /// لما الجوال مفعّل «تقليل الحركة» كل شيء يصير fade بمدة quick.
  static bool reduced(BuildContext context) => MediaQuery.disableAnimationsOf(context);

  static Duration of(BuildContext context, Duration d) => reduced(context) ? quick : d;
}

/// `elevation` — ظلال ناعمة في الفاتح، وفي الداكن نعتمد على لون السطح.
abstract final class AppShadows {
  static List<BoxShadow> card(Color shadow) =>
      [BoxShadow(offset: const Offset(0, 2), blurRadius: 8, color: shadow)];
  static List<BoxShadow> raised(Color shadow) =>
      [BoxShadow(offset: const Offset(0, 6), blurRadius: 20, spreadRadius: -4, color: shadow)];
  static List<BoxShadow> sheet(Color shadow) =>
      [BoxShadow(offset: const Offset(0, -4), blurRadius: 24, color: shadow)];
}
