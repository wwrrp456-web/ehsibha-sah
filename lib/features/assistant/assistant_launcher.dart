import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../assistant/assistant_controller.dart';
import 'assistant_screen.dart';

/// يفتح معيار بسياق الدرس الحالي (ومن التمرين: السؤال وإجابة المتعلّم).
/// [autoHint] يطلب تلميح واحد مباشرة (زر «اسأل معيار خطوة بخطوة»).
void openAssistant(
  BuildContext context,
  WidgetRef ref, {
  String? lessonId,
  int? exerciseIndex,
  String? userAnswer,
  bool autoHint = false,
}) {
  ref.read(assistantProvider.notifier).setContext(
        AssistantContext(lessonId: lessonId, exerciseIndex: exerciseIndex, userAnswer: userAnswer),
      );
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AssistantScreen(standalone: true, autoHint: autoHint)));
}
