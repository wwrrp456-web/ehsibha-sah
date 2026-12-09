import 'dart:convert';
import 'dart:io';

import 'package:ehsibha_sah/content/content_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ContentLibrary lib;

  setUpAll(() async {
    lib = await ContentRepository(rootBundle).load();
  });

  group('تحميل المحتوى كما هو', () {
    test('الأعداد تطابق دليل المحتوى: 6 / 50 / 150 / 48 / 12', () {
      expect(lib.units.length, 6);
      expect(lib.lessonCount, 50);
      expect(lib.exerciseCount, 150);
      expect(lib.unitTestQuestionCount, 48);
      expect(lib.placementTest.questions.length, 12);
    });

    test('عدد دروس كل وحدة حسب جدول الملفات', () {
      expect(lib.units.map((u) => u.lessons.length).toList(), [8, 9, 10, 8, 8, 7]);
      for (final u in lib.units) {
        expect(u.unitTest.length, 8, reason: 'اختبار الوحدة ${u.unitId}');
        for (final l in u.lessons) {
          expect(l.exercises.length, 3, reason: l.id);
        }
      }
    });

    test('كل ملف JSON مسجّل في pubspec ومقروء', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final files = Directory('assets/content').listSync().whereType<File>().where((f) => f.path.endsWith('.json'));
      expect(files.length, 7);
      for (final f in files) {
        final name = f.uri.pathSegments.last;
        expect(pubspec, contains('assets/content/$name'));
      }
    });

    test('النماذج ما تضيّع ولا حقل (مقارنة مع JSON الخام)', () {
      for (var i = 0; i < lib.units.length; i++) {
        final raw = jsonDecode(File(ContentRepository.unitFiles[i]).readAsStringSync()) as Map<String, dynamic>;
        final unit = lib.units[i];
        expect(unit.titleAr, raw['title_ar']);
        final rawLessons = raw['lessons'] as List<dynamic>;
        for (var j = 0; j < rawLessons.length; j++) {
          final rl = rawLessons[j] as Map<String, dynamic>;
          final l = unit.lessons[j];
          expect(l.id, rl['id']);
          expect(l.explanation, rl['explanation']);
          expect(l.realLife, rl['real_life']);
          expect(l.whereUsed, rl['where_used']);
          expect(l.steps, rl['steps']);
          expect(l.terms.map((t) => {'ar': t.ar, 'en': t.en}).toList(), rl['terms']);
          final we = rl['worked_example'] as Map<String, dynamic>;
          expect(l.workedExample.problem, we['problem']);
          expect(l.workedExample.solutionSteps, we['solution_steps']);
          expect(l.workedExample.answer, we['answer']);
          expect(l.interactive?.jsonValue, rl['interactive']);
          final rex = rl['exercises'] as List<dynamic>;
          for (var k = 0; k < rex.length; k++) {
            final e = rex[k] as Map<String, dynamic>;
            expect(l.exercises[k].q, e['q']);
            expect(l.exercises[k].choices, e['choices']);
            expect(l.exercises[k].answerIndex, e['answer_index']);
            expect(l.exercises[k].hint, e['hint']);
          }
        }
      }
    });
  });

  group('الرسوم التفاعلية حسب جدول دليل المحتوى', () {
    const expected = {
      'number_line': ['u1l1', 'u1l2', 'u2l5', 'u3l7'],
      'fraction_bar': ['u2l1', 'u2l2', 'u2l3', 'u2l4', 'u2l6'],
      'balance_scale': ['u3l4', 'u3l5', 'u3l6'],
      'shape_area': ['u1l6', 'u3l3', 'u4l4', 'u4l5', 'u4l8'],
      'angle': ['u4l1', 'u4l2', 'u4l3'],
      'right_triangle': ['u4l6'],
      'coordinate_plane': ['u3l9', 'u4l7'],
      'bar_chart': ['u5l2', 'u5l3', 'u5l4', 'u5l5'],
      'probability_spinner': ['u5l6', 'u5l7'],
      'function_graph': ['u6l1', 'u6l2', 'u6l3', 'u6l4', 'u6l5', 'u6l6', 'u6l7'],
    };

    test('كل نوع في دروسه بالضبط', () {
      final actual = <String, List<String>>{};
      for (final l in lib.allLessons) {
        if (l.interactive != null) (actual[l.interactive!.jsonValue] ??= []).add(l.id);
      }
      for (final e in expected.entries) {
        expect(actual[e.key]?..sort(), [...e.value]..sort(), reason: e.key);
      }
      expect(actual.keys.toSet(), expected.keys.toSet());
    });

    test('ترتيب البطاقات: 7، أو 6 بدون «جرّب بنفسك»', () {
      expect(lib.lesson('u1l1')!.cards, LessonCard.values);
      final noInteractive = lib.lesson('u3l1')!;
      expect(noInteractive.interactive, isNull);
      expect(noInteractive.cards.length, 6);
      expect(noInteractive.cards, isNot(contains(LessonCard.interactive)));
    });
  });

  group('سلامة المحتوى', () {
    test('id الدرس يطابق الوحدة، ورقم العرض حسب الترتيب', () {
      for (final u in lib.units) {
        for (var i = 0; i < u.lessons.length; i++) {
          expect(u.lessons[i].id, startsWith('u${u.unitId}l'));
          expect(u.lessons[i].number, i + 1);
        }
      }
    });

    test('الوحدة 1: القوى والجذور قبل ترتيب العمليات، والباقي بترتيب الـ id', () {
      expect(lib.unit(1)!.lessons.map((l) => l.id), ['u1l1', 'u1l2', 'u1l3', 'u1l5', 'u1l6', 'u1l4', 'u1l7', 'u1l8']);
      expect(lib.lesson('u1l5')!.number, 4);
      expect(lib.lesson('u1l4')!.number, 6);
      for (final u in lib.units.skip(1)) {
        for (var i = 0; i < u.lessons.length; i++) {
          expect(u.lessons[i].id, 'u${u.unitId}l${i + 1}');
        }
      }
    });

    test('كل lesson_id في اختبار الوحدة يشير لدرس من نفس الوحدة', () {
      for (final u in lib.units) {
        for (final q in u.unitTest) {
          expect(u.lessonById(q.lessonId), isNotNull, reason: q.lessonId);
        }
      }
    });

    test('اختبار تحديد المستوى: سؤالان من كل وحدة', () {
      final perUnit = <int, int>{};
      for (final q in lib.placementTest.questions) {
        perUnit[q.unitId] = (perUnit[q.unitId] ?? 0) + 1;
      }
      expect(perUnit, {1: 2, 2: 2, 3: 2, 4: 2, 5: 2, 6: 2});
      expect(lib.placementTest.dontKnowLabel, 'ما أعرف');
    });
  });
}
