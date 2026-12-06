import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/character.dart';

/// حالة فاضية لطيفة لتبويب ميزته جاية في مرحلة لاحقة.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({
    super.key,
    required this.title,
    required this.message,
    this.kind = CharacterKind.meyar,
    this.mood = CharacterMood.thinking,
  });

  const ComingSoonScreen.assistant({super.key})
      : title = 'معيار، مساعدك الذكي',
        message = 'معيار بيشرح لك ويعطيك تلميحات وأنت في الدرس. يوصل في المرحلة 3.\nالحين الدروس والتمارين شغّالة كاملة بدون إنترنت.',
        kind = CharacterKind.meyar,
        mood = CharacterMood.thinking;

  final String title;
  final String message;
  final CharacterKind kind;
  final CharacterMood mood;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: [
                Character(kind, mood, size: AppSizes.characterLg * 0.8),
                const SizedBox(height: AppSpacing.lg),
                Text(title, style: context.type.headline, textAlign: TextAlign.center),
                const SizedBox(height: AppSpacing.xs),
                Text(message,
                    style: context.type.body.copyWith(color: context.colors.textSecondary), textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      );
}
