import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/content_repository.dart';
import '../../core/widgets/common.dart';
import '../../progress/progress_controller.dart';
import '../shell/app_shell.dart';
import 'lesson_screen.dart';

/// فتح درس من أي مكان، مع احترام القفل.
Future<void> openLesson(BuildContext context, WidgetRef ref, Lesson lesson, {bool replace = false}) async {
  final rules = ref.read(rulesProvider);
  if (rules == null) return;
  if (!rules.isLessonUnlocked(lesson.id)) {
    showToast(context, Strings.locked);
    return;
  }
  // أول درس بدون اختبار تحديد المستوى: يبدأ من الوحدة 1.
  if (ref.read(progressProvider).placement == null) {
    await ref.read(progressProvider.notifier).skipPlacement();
  }
  if (!context.mounted) return;
  final route = MaterialPageRoute<void>(builder: (_) => LessonScreen(lessonId: lesson.id));
  replace ? Navigator.of(context).pushReplacement(route) : Navigator.of(context).push(route);
}

/// يرجع لخريطة الدروس على وحدة الدرس.
void backToMap(BuildContext context, WidgetRef ref, int unitId) {
  ref.read(selectedUnitProvider.notifier).select(unitId);
  ref.read(tabProvider.notifier).go(AppTab.map);
  Navigator.of(context).popUntil((r) => r.isFirst);
}
