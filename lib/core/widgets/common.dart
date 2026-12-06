import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import 'app_icon.dart';

/// شريحة صغيرة بأيقونة ونص (نوع البطاقة في الدرس، اسم الدرس في التمرين).
class InfoChip extends StatelessWidget {
  const InfoChip({super.key, required this.label, this.icon});

  final String label;
  final AppIcons? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 6),
      decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: AppRadius.chip),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            AppIcon(icon!, size: AppSizes.iconSm, color: scheme.onPrimaryContainer),
            const SizedBox(width: 6),
          ],
          Text(label, style: context.type.label.copyWith(color: scheme.onPrimaryContainer)),
        ],
      ),
    );
  }
}

/// فقاعة كلام الشخصية.
class SpeechBubble extends StatelessWidget {
  const SpeechBubble({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
          boxShadow: AppShadows.card(context.colors.shadow),
        ),
        child: DefaultTextStyle.merge(style: context.type.body, child: child),
      );
}

/// بطاقة سطح بزوايا 24 وظل ناعم (الفاتح) أو حد خفيف (الداكن).
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(AppSpacing.cardPadding)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Material (مو Container ملوّن) عشان ListTile وInkWell يرسمون فوقه صح.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.card,
        boxShadow: dark ? null : AppShadows.card(context.colors.shadow),
      ),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: dark ? BorderSide(color: context.colors.palette.outline) : BorderSide.none,
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// رسالة قصيرة أسفل الشاشة.
void showToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 2)));
}

/// نصوص متكررة في الواجهة (لهجة بسيطة، الدستور IX).
abstract final class Strings {
  static const locked = 'مقفل: خلّص اللي قبله أول';
  static const assistantLater = 'معيار المساعد يوصل في المرحلة 3. الحين كمّل الدرس عادي.';
  static const unitTestLater = 'اختبار الوحدة يوصل في التحديث الجاي (المرحلة 2).';
  static const reportLater = 'زر «بلّغ عن خطأ» يوصل قريباً.';
}
