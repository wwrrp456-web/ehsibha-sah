import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// أيقونات الهوية (design/identity/icons، 24×24، خط 2، currentColor).
enum AppIcons {
  assistant,
  back,
  backup,
  bell,
  correct,
  hint,
  home,
  key,
  lesson,
  lock,
  map,
  moon,
  offline,
  practice,
  quiz,
  report,
  settings,
  sound,
  star,
  stats,
  streak,
  wrong;

  String get asset => 'assets/icons/$name.svg';
}

/// أيقونة من الهوية بلون [color] (الافتراضي لون IconTheme).
class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {super.key, this.size, this.color, this.semanticLabel});

  final AppIcons icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? AppSizes.icon;
    final c = color ?? theme.color ?? Theme.of(context).colorScheme.onSurface;
    return SvgPicture.asset(
      icon.asset,
      width: s,
      height: s,
      theme: SvgTheme(currentColor: c),
      colorFilter: ColorFilter.mode(c, BlendMode.srcIn),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}
