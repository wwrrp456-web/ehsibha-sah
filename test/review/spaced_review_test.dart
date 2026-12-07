import 'package:ehsibha_sah/content/content_repository.dart';
import 'package:ehsibha_sah/content/life_content.dart';
import 'package:ehsibha_sah/progress/models/app_settings.dart';
import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:ehsibha_sah/progress/progress_store.dart';
import 'package:ehsibha_sah/review/spaced_review.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ContentLibrary content;
  late LifeLibrary life;
  setUpAll(() async {
    content = await ContentRepository(rootBundle).load();
    life = await LifeLibrary.load(rootBundle);
  });

  group('ملفات «من حياتك» والخرائط', () {
    test('كل الدروس الخمسين لها موقف وخريطة و3 أسئلة مراجعة، وكل وحدة لها خريطة', () {
      expect(life.lessonCount, 50);
      expect(life.problemsAgainst(content), isEmpty);
      for (final id in life.lessonIds) {
        final l = life.lesson(id)!;
        expect(l.life.questions.length, 2, reason: id);
        expect(l.review.length, 3, reason: id);
        for (final q in [...l.life.questions, ...l.review]) {
          expect(q.choices.toSet().length, q.choices.length, reason: '$id: خيارات مكررة');
        }
        for (final q in l.life.questions) {
          expect(q.hint, isNotNull, reason: '$id: «من حياتك» بدون تلميح');
        }
      }
      for (final u in content.units) {
        final m = life.unit(u.unitId)!;
        for (final lesson in u.lessons.skip(1)) {
          expect(m.linksTo(lesson.id), isNotEmpty, reason: '${lesson.id}: ما له رابط في خريطة الوحدة');
        }
      }
    });

    test('الأجوبة الصحيحة موزّعة (مو دايم في نفس المكان)', () {
      final counts = <int, int>{};
      for (final id in life.lessonIds) {
        final l = life.lesson(id)!;
        for (final q in [...l.life.questions, ...l.review]) {
          counts[q.answerIndex] = (counts[q.answerIndex] ?? 0) + 1;
        }
      }
      expect(counts.keys.length, greaterThanOrEqualTo(4));
    });
  });

  group('الفواصل الزمنية', () {
    final now = DateTime(2026, 12, 7, 20);

    test('أول جدولة: بكرة، مرحلة 0', () {
      final i = SpacedReview.firstSchedule(now);
      expect(i.stage, 0);
      expect(i.due, '2026-12-08');
    });

    test('كلها صح: 1 ← 3 ← 7 ← 30 يوم، وبعدها يبقى 30', () {
      var i = const ReviewItem(stage: 0, due: '2026-12-07');
      final dues = <String>[];
      for (var k = 0; k < 5; k++) {
        i = SpacedReview.applyResult(i, correct: 2, total: 2, now: now);
        dues.add(i.due);
      }
      expect(dues, ['2026-12-10', '2026-12-14', '2027-01-06', '2027-01-06', '2027-01-06']);
      expect(i.reviews, 5);
      expect(i.lapses, 0);
    });

    test('غلطة وحدة ترجع مرحلة، وغلطتين ترجع من الأول (بكرة)', () {
      const i = ReviewItem(stage: 3, due: '2026-12-07');
      final one = SpacedReview.applyResult(i, correct: 1, total: 2, now: now);
      expect(one.stage, 2);
      expect(one.due, '2026-12-14');
      expect(one.lapses, 1);
      final two = SpacedReview.applyResult(i, correct: 1, total: 3, now: now);
      expect(two.stage, 0);
      expect(two.due, '2026-12-08');
    });

    test('الدروس المكتملة قبل التحديث تدخل المراجعة تلقائياً (يوم بعد إكمالها)', () {
      const p = Progress(completedLessons: {'u1l1': '2026-12-01', 'u1l2': '2026-12-07'});
      final items = SpacedReview.itemsOf(p);
      expect(items['u1l1']!.due, '2026-12-02');
      expect(SpacedReview.dueLessons(p, now), ['u1l1']);
      expect(SpacedReview.nextDueAfterToday(p, now), '2026-12-08');
    });

    test('المستحق: الأقدم أولاً، والجلسة حدها 5 دروس بسؤالين', () {
      final p = Progress(completedLessons: {
        for (final l in content.unit(1)!.lessons) l.id: '2026-12-0${l.number % 6 + 1}',
      });
      final due = SpacedReview.dueLessons(p, now);
      expect(due.length, 8);
      final days = [for (final id in due) SpacedReview.itemsOf(p)[id]!.due];
      expect(days, [...days]..sort());
      final session = SpacedReview.buildSession(p, now, content, life);
      expect(session.map((q) => q.lessonId).toSet().length, SpacedReview.maxLessonsPerSession);
      expect(session.length, SpacedReview.maxLessonsPerSession * 2);
    });

    test('الأسئلة تتناوب بين المراجعة والتمارين، والدرس الضعيف ياخذ 3', () {
      final lesson = content.lesson('u2l3')!;
      final l = life.lesson('u2l3')!;
      final first = SpacedReview.questionsFor(lesson, l, const ReviewItem(stage: 0, due: 'x'));
      expect(first.map((q) => q.q), [l.review[0].q, lesson.exercises[0].q]);
      final second = SpacedReview.questionsFor(lesson, l, const ReviewItem(stage: 1, due: 'x', reviews: 1));
      expect(second.map((q) => q.q), [l.review[1].q, lesson.exercises[1].q]);
      final weak = SpacedReview.questionsFor(lesson, l, const ReviewItem(stage: 0, due: 'x', lapses: 1, reviews: 2));
      expect(weak.length, 3);
    });
  });

  group('الحفظ والنسخة الاحتياطية', () {
    test('المراجعة تنحفظ وترجع في JSON والنسخة الاحتياطية', () {
      const p = Progress(
        completedLessons: {'u1l1': '2026-12-06'},
        reviews: {'u1l1': ReviewItem(stage: 2, due: '2026-12-14', lastReviewed: '2026-12-07', lapses: 1, reviews: 3)},
      );
      final text = BackupCodec.encode(p, AppSettings.defaults);
      final back = BackupCodec.decodeFull(text).progress;
      expect(back.reviews['u1l1'], p.reviews['u1l1']);
    });

    test('نسخة احتياطية قديمة بدون مراجعة تنفتح عادي', () {
      final json = const Progress(completedLessons: {'u1l1': '2026-12-06'}).toJson()..remove('reviews');
      final p = Progress.fromJson(json);
      expect(p.reviews, isEmpty);
      expect(SpacedReview.itemsOf(p)['u1l1']!.due, '2026-12-07');
    });
  });
}
