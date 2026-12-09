import 'dart:math' as math;

import 'package:ehsibha_sah/content/tricks_content.dart';
import 'package:ehsibha_sah/progress/models/progress.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// يحسب «a × b» أو «a ÷ b» من نص سؤال التحدي.
int _solve(String q) {
  final m = RegExp(r'(\d+) ([×÷]) (\d+)').firstMatch(q)!;
  final a = int.parse(m.group(1)!), b = int.parse(m.group(3)!);
  return m.group(2) == '×' ? a * b : a ~/ b;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TricksLibrary lib;
  setUpAll(() async => lib = await TricksLibrary.load(rootBundle));

  group('ملف صندوق الحيل', () {
    test('12 حيلة، لكل وحدة 3 أسئلة بتلميح وشرح، والخيارات ما تتكرر', () {
      expect(lib.tricks.length, 12);
      expect(lib.groups.map((g) => g.id), ['multiply', 'divide']);
      expect(lib.tricks.map((t) => t.id).toSet().length, 12);
      for (final t in lib.tricks) {
        expect(lib.groups.any((g) => g.id == t.group), isTrue, reason: t.id);
        expect(t.questions.length, 3, reason: t.id);
        expect(t.steps.length, greaterThanOrEqualTo(3), reason: t.id);
        for (final q in t.questions) {
          expect(q.hint, isNotNull, reason: t.id);
          expect(q.choices.toSet().length, q.choices.length, reason: '${t.id}: خيارات مكررة');
          // «/» تنعرض كسر في MathText، فالقسمة لازم تنكتب «÷».
          expect('${q.q}${q.choices.join()}${q.explain}'.contains('/'), isFalse, reason: t.id);
        }
      }
    });

    test('الأجوبة الصحيحة موزّعة (مو دايم أول خيار)', () {
      final counts = <int, int>{};
      for (final t in lib.tricks) {
        for (final q in t.questions) {
          counts[q.answerIndex] = (counts[q.answerIndex] ?? 0) + 1;
        }
      }
      expect(counts.length, greaterThanOrEqualTo(3));
      expect(counts.values.reduce(math.max), lessThan(36 * 0.5));
    });

    test('أسئلة الضرب والقسمة المباشرة جوابها صح بالحساب', () {
      final direct = RegExp(r'^كم (\d+) ([×÷]) (\d+)؟');
      var checked = 0;
      for (final t in lib.tricks) {
        for (final q in t.questions) {
          final m = direct.firstMatch(q.q);
          if (m == null) continue;
          expect(q.correctChoice, '${_solve(q.q)}', reason: '${t.id}: ${q.q}');
          checked++;
        }
      }
      expect(checked, greaterThanOrEqualTo(15));
    });

    test('كل الحيل مع بعض تلوّن جدول 10×10 كامل', () {
      final all = lib.coveredBy(lib.tricks.map((t) => t.id));
      expect(all.length, 100);
      expect(TricksLibrary.remainingFacts(all, commutative: true), 0);
    });

    test('«باقي لك»: 100 في البداية، و55 بعد حيلة التبديل', () {
      expect(TricksLibrary.remainingFacts({}, commutative: false), 100);
      expect(TricksLibrary.remainingFacts({}, commutative: true), 55);
      // جدول 5 لحاله: 19 خانة (10 + 10 − 5 × 5).
      final five = lib.coveredBy(['t4']);
      expect(five.length, 19);
      expect(TricksLibrary.remainingFacts(five, commutative: true), 55 - 10);
    });

    test('الحيلة اللي تساعد: الحقائق العنيدة أول، ثم الجدول الأسهل', () {
      expect(lib.helperFor(8, 7)?.id, 't9');
      expect(lib.helperFor(5, 7)?.id, 't4');
      expect(lib.helperFor(9, 3)?.id, 't5');
      expect(lib.helperFor(10, 9)?.id, 't2');
      expect(lib.helperFor(7, 3)?.id, 't6');
      expect(lib.after('t1')?.id, 't2');
      expect(lib.after('t12'), isNull);
    });
  });

  group('التحدي السريع', () {
    test('10 أسئلة بدون تكرار، 3 منها قسمة، وكل جواب صح بالحساب (100 تحدي عشوائي)', () {
      for (var seed = 0; seed < 100; seed++) {
        final qs = TricksChallenge(lib, random: math.Random(seed)).generate();
        expect(qs.length, TricksChallenge.length);
        expect(qs.where((q) => q.q.contains('÷')).length, TricksChallenge.divisions);
        expect(qs.map((q) => q.q).toSet().length, qs.length);
        for (final q in qs) {
          expect(q.choices.length, 4);
          expect(q.choices.toSet().length, 4, reason: q.q);
          expect(q.choices.every((c) => int.parse(c) > 0), isTrue, reason: q.q);
          expect(q.correctChoice, '${_solve(q.q)}', reason: q.q);
          expect(q.trickId, isNotNull, reason: q.q);
        }
      }
    });
  });

  group('التقدّم', () {
    test('الحيل وأحسن نتيجة تدخل النسخة الاحتياطية، والنسخ القديمة بدونها تنفتح', () {
      const p = Progress(tricksDone: {'t1': '2026-12-09'}, trickChallengeBest: 7);
      final back = Progress.fromJson(p.toJson());
      expect(back.tricksDone, {'t1': '2026-12-09'});
      expect(back.trickChallengeBest, 7);

      final old = p.toJson()..remove('tricks_done')..remove('trick_challenge_best');
      final fromOld = Progress.fromJson(old);
      expect(fromOld.tricksDone, isEmpty);
      expect(fromOld.trickChallengeBest, isNull);
    });
  });
}
