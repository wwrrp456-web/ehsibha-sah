import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// صفّور يشجّع ويحتفل، ومعيار يشرح ويلمّح (وجه المساعد).
enum CharacterKind { saffour, meyar }

enum CharacterMood { welcome, thinking, celebrate, encourage }

/// الشخصيتان من design/characters/svg (المعتمدة v1.0).
/// الحركة (Lottie) لاحقاً في المرحلة 5؛ الحين رسم ثابت مع قفزة خفيفة اختيارية.
class Character extends StatelessWidget {
  const Character(this.kind, this.mood, {super.key, this.size = 120, this.semanticLabel});

  final CharacterKind kind;
  final CharacterMood mood;
  final double size;
  final String? semanticLabel;

  String get asset => 'assets/characters/${kind.name}-${mood.name}.svg';

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        asset,
        width: size,
        height: size,
        semanticsLabel: semanticLabel ?? (kind == CharacterKind.saffour ? 'صفّور' : 'معيار'),
      );
}
