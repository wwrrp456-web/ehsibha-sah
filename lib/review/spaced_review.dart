import 'package:flutter/foundation.dart';

import '../content/content_repository.dart';
import '../content/life_content.dart';
import '../progress/models/progress.dart';

/// سؤال في جلسة المراجعة، مع الدرس اللي جاي منه.
@immutable
class ReviewQuestion {
  const ReviewQuestion(this.lessonId, this.question);

  final String lessonId;
  final LifeQuestion question;
}

/// قواعد المراجعة المتباعدة (دوال نقية، تُختبر بدون واجهة).
abstract final class SpacedReview {
  /// الفواصل بالأيام حسب المرحلة.
  static const intervals = [1, 3, 7, 30];

  /// جلسة اليوم: كم درس بالأكثر (تقريباً 5 دقايق).
  static const maxLessonsPerSession = 5;

  static int intervalFor(int stage) => intervals[stage.clamp(0, intervals.length - 1)];

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  static String addDays(String day, int days) {
    final d = parseDayKey(day);
    return dayKey(DateTime(d.year, d.month, d.day + days));
  }

  /// أول جدولة بعد إكمال الدرس: يرجع بكرة.
  static ReviewItem firstSchedule(DateTime now) => ReviewItem(stage: 0, due: dayKey(_day(now).add(const Duration(days: 1))));

  /// نتيجة مراجعة درس: كلها صح ← المرحلة التالية. غلطة وحدة ← مرحلة لورا.
  /// غلطتين فأكثر ← من الأول. المراجعة الجاية بعد فاصل المرحلة الجديدة.
  static ReviewItem applyResult(ReviewItem item, {required int correct, required int total, required DateTime now}) {
    final wrong = total - correct;
    final int stage;
    if (wrong <= 0) {
      stage = item.stage + 1;
    } else if (wrong == 1) {
      stage = item.stage > 0 ? item.stage - 1 : 0;
    } else {
      stage = 0;
    }
    final today = dayKey(now);
    return ReviewItem(
      stage: stage,
      due: addDays(today, intervalFor(stage)),
      lastReviewed: today,
      lapses: item.lapses + (wrong > 0 ? 1 : 0),
      reviews: item.reviews + 1,
    );
  }

  /// كل الدروس في المراجعة: المحفوظة + أي درس مكتمل قبل هذي الميزة (يرجع بعد يوم من إكماله).
  static Map<String, ReviewItem> itemsOf(Progress p) => {
        for (final e in p.completedLessons.entries)
          e.key: p.reviews[e.key] ?? ReviewItem(stage: 0, due: addDays(e.value, 1)),
        ...p.reviews,
      };

  /// الدروس المستحقة اليوم، الأقدم أولاً ثم الأضعف.
  static List<String> dueLessons(Progress p, DateTime now) {
    final today = dayKey(now);
    final items = itemsOf(p).entries.where((e) => e.value.due.compareTo(today) <= 0).toList()
      ..sort((a, b) {
        final c = a.value.due.compareTo(b.value.due);
        if (c != 0) return c;
        final s = a.value.stage.compareTo(b.value.stage);
        return s != 0 ? s : a.key.compareTo(b.key);
      });
    return [for (final e in items) e.key];
  }

  /// أقرب مراجعة جاية بعد اليوم (للرئيسية لما ما فيه شي مستحق).
  static String? nextDueAfterToday(Progress p, DateTime now) {
    final today = dayKey(now);
    final later = [for (final i in itemsOf(p).values) if (i.due.compareTo(today) > 0) i.due]..sort();
    return later.isEmpty ? null : later.first;
  }

  /// أسئلة درس واحد في الجلسة: سؤالين، وثلاثة لو الدرس ضعيف (مرحلة 0 بعد غلط).
  /// الأسئلة تتناوب بين أسئلة المراجعة الجديدة وتمارين الدرس الأصلية.
  static List<LifeQuestion> questionsFor(Lesson lesson, LifeLesson? life, ReviewItem item) {
    final pool = <LifeQuestion>[];
    final review = life?.review ?? const <LifeQuestion>[];
    final exercises = [
      for (final e in lesson.exercises)
        LifeQuestion(q: e.q, choices: e.choices, answerIndex: e.answerIndex, explain: e.hint),
    ];
    final n = review.length > exercises.length ? review.length : exercises.length;
    for (var i = 0; i < n; i++) {
      if (i < review.length) pool.add(review[i]);
      if (i < exercises.length) pool.add(exercises[i]);
    }
    if (pool.isEmpty) return const [];
    final count = (item.lapses > 0 && item.stage == 0) ? 3 : 2;
    final start = (item.reviews * 2) % pool.length;
    return [for (var i = 0; i < count && i < pool.length; i++) pool[(start + i) % pool.length]];
  }

  /// جلسة اليوم: حتى [maxLessonsPerSession] دروس مستحقة، أسئلتها بالترتيب.
  static List<ReviewQuestion> buildSession(Progress p, DateTime now, ContentLibrary content, LifeLibrary life) {
    final items = itemsOf(p);
    final out = <ReviewQuestion>[];
    var lessons = 0;
    for (final id in dueLessons(p, now)) {
      if (lessons >= maxLessonsPerSession) break;
      final lesson = content.lesson(id);
      if (lesson == null) continue;
      final qs = questionsFor(lesson, life.lesson(id), items[id]!);
      if (qs.isEmpty) continue;
      lessons++;
      out.addAll([for (final q in qs) ReviewQuestion(id, q)]);
    }
    return out;
  }
}
