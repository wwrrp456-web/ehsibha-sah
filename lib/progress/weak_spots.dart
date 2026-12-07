import '../content/content_repository.dart';
import 'models/progress.dart';

/// درس ضعيف: كم مرة غلط في تمارينه، وهل ظهر في أسئلة اختبار وحدته الخاطئة.
class WeakSpot {
  const WeakSpot({required this.lesson, required this.exerciseMistakes, required this.unitTestWrong});

  final Lesson lesson;
  final int exerciseMistakes;

  /// الدرس مرتبط بسؤال خاطئ في آخر محاولة لاختبار وحدته.
  final bool unitTestWrong;

  int get score => exerciseMistakes + (unitTestWrong ? 2 : 0);
}

/// نقاط الضعف: دروس فيها أخطاء تمارين أو مرتبطة بأسئلة اختبار خاطئة (`lesson_id`).
/// مرتبة من الأضعف، والتعادل بترتيب الدروس في المحتوى.
List<WeakSpot> computeWeakSpots(ContentLibrary content, Progress progress, {int limit = 5}) {
  final wrongInTests = {for (final r in progress.unitTests.values) ...r.lastWrongLessonIds};
  final spots = <WeakSpot>[];
  for (final unit in content.units) {
    for (final lesson in unit.lessons) {
      final mistakes = progress.exerciseMistakes[lesson.id] ?? 0;
      final wrong = wrongInTests.contains(lesson.id);
      if (mistakes > 0 || wrong) {
        spots.add(WeakSpot(lesson: lesson, exerciseMistakes: mistakes, unitTestWrong: wrong));
      }
    }
  }
  // sort مستقر في Dart، فالتعادل يحافظ على ترتيب المحتوى.
  spots.sort((a, b) => b.score.compareTo(a.score));
  return spots.take(limit).toList();
}

/// آخر 7 أيام (الأقدم أولاً، واليوم الأخير): عدد التمارين المحلولة في كل يوم.
/// يوم فيه نشاط (درس مكتمل) بدون عدّاد يظهر بقيمة 1 على الأقل.
List<({DateTime day, int count, bool active})> weekActivity(Progress progress, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final active = progress.streak.activeDays.toSet();
  return [
    for (var i = 6; i >= 0; i--)
      () {
        final day = today.subtract(Duration(days: i));
        final key = dayKey(day);
        final n = progress.dailyExercises[key] ?? 0;
        final isActive = active.contains(key) || n > 0;
        return (day: day, count: n == 0 && isActive ? 1 : n, active: isActive);
      }(),
  ];
}
