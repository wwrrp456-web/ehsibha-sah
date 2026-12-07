import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'content_repository.dart';
import 'models/json_read.dart';

/// سؤال في «من حياتك» أو المراجعة: نفس شكل التمرين + شرح يظهر بعد الإجابة.
class LifeQuestion extends ChoiceQuestion {
  const LifeQuestion({
    required super.q,
    required super.choices,
    required super.answerIndex,
    required this.explain,
    this.hint,
  });

  final String explain;

  /// التلميح بعد أول غلطة («من حياتك» فقط).
  final String? hint;

  factory LifeQuestion.fromJson(Json j, String path) {
    final (q, choices, answerIndex) = ChoiceQuestion.readCommon(j, path);
    final hint = j['hint'];
    return LifeQuestion(
      q: q,
      choices: choices,
      answerIndex: answerIndex,
      explain: reqString(j, 'explain', path),
      hint: hint is String && hint.trim().isNotEmpty ? hint : null,
    );
  }
}

/// «من حياتك»: موقف واقعي يحلّه المتعلّم على خطوتين، والقاعدة تطلع منه.
@immutable
class LifeScenario {
  const LifeScenario({required this.title, required this.story, required this.questions, required this.takeaway});

  final String title;
  final String story;
  final List<LifeQuestion> questions;
  final String takeaway;

  factory LifeScenario.fromJson(Json j, String path) => LifeScenario(
        title: reqString(j, 'title', path),
        story: reqString(j, 'story', path),
        questions: reqObjectList(j, 'questions', path, LifeQuestion.fromJson),
        takeaway: reqString(j, 'takeaway', path),
      );
}

/// «خريطة الدرس»: بطاقة تذكّر بالقاعدة وسببها وصورتها.
@immutable
class LessonMapCard {
  const LessonMapCard({
    required this.rule,
    required this.why,
    required this.picture,
    required this.example,
    required this.trap,
  });

  final String rule;
  final String why;
  final String picture;
  final String example;
  final String trap;

  factory LessonMapCard.fromJson(Json j, String path) => LessonMapCard(
        rule: reqString(j, 'rule', path),
        why: reqString(j, 'why', path),
        picture: reqString(j, 'picture', path),
        example: reqString(j, 'example', path),
        trap: reqString(j, 'trap', path),
      );
}

@immutable
class LifeLesson {
  const LifeLesson({required this.lessonId, required this.life, required this.map, required this.review});

  final String lessonId;
  final LifeScenario life;
  final LessonMapCard map;

  /// أسئلة مراجعة جديدة (مو نسخ من التمارين).
  final List<LifeQuestion> review;
}

@immutable
class UnitMapLink {
  const UnitMapLink({required this.from, required this.to, required this.text});

  final String from;
  final String to;
  final String text;

  factory UnitMapLink.fromJson(Json j, String path) =>
      UnitMapLink(from: reqString(j, 'from', path), to: reqString(j, 'to', path), text: reqString(j, 'text', path));
}

/// «خريطة الوحدة»: الفكرة الكبيرة وكيف تبني الدروس على بعض.
@immutable
class UnitMap {
  const UnitMap({required this.unitId, required this.bigIdea, required this.links});

  final int unitId;
  final String bigIdea;
  final List<UnitMapLink> links;

  List<UnitMapLink> linksTo(String lessonId) => [for (final l in links) if (l.to == lessonId) l];
}

/// كل الإضافات (assets/life/unitN.json). ملفات منفصلة: المحتوى الأصلي ما ينلمس.
@immutable
class LifeLibrary {
  const LifeLibrary(this._lessons, this._units);

  static const empty = LifeLibrary({}, {});
  static String assetFor(int unitId) => 'assets/life/unit$unitId.json';

  final Map<String, LifeLesson> _lessons;
  final Map<int, UnitMap> _units;

  LifeLesson? lesson(String id) => _lessons[id];
  UnitMap? unit(int id) => _units[id];
  Iterable<String> get lessonIds => _lessons.keys;
  int get lessonCount => _lessons.length;

  /// يقرأ ملف وحدة واحد ويضيفه.
  static (UnitMap, Map<String, LifeLesson>) parseUnit(Json json, String path) {
    final unitId = req<int>(json, 'unit_id', path);
    final um = req<Json>(json, 'unit_map', path);
    final map = UnitMap(
      unitId: unitId,
      bigIdea: reqString(um, 'big_idea', '$path.unit_map'),
      links: reqObjectList(um, 'links', '$path.unit_map', UnitMapLink.fromJson),
    );
    final lessons = req<Map<String, dynamic>>(json, 'lessons', path);
    return (
      map,
      {
        for (final e in lessons.entries)
          e.key: () {
            final p = '$path.lessons.${e.key}';
            final v = e.value as Json;
            return LifeLesson(
              lessonId: e.key,
              life: LifeScenario.fromJson(req<Json>(v, 'life', p), '$p.life'),
              map: LessonMapCard.fromJson(req<Json>(v, 'map', p), '$p.map'),
              review: reqObjectList(v, 'review', p, LifeQuestion.fromJson),
            );
          }(),
      },
    );
  }

  /// يتأكد إن كل درس في المحتوى له إضافة، وإن الروابط تشير لدروس موجودة.
  List<String> problemsAgainst(ContentLibrary content) {
    final problems = <String>[];
    for (final unit in content.units) {
      final um = _units[unit.unitId];
      if (um == null) {
        problems.add('الوحدة ${unit.unitId}: ما لها خريطة');
        continue;
      }
      final ids = [for (final l in unit.lessons) l.id];
      for (final l in um.links) {
        if (!ids.contains(l.from) || !ids.contains(l.to)) problems.add('رابط ${l.from}→${l.to}: درس مو في الوحدة');
      }
      for (final id in ids) {
        final ll = _lessons[id];
        if (ll == null) {
          problems.add('$id: ما له «من حياتك»');
          continue;
        }
        if (ll.life.questions.isEmpty) problems.add('$id: «من حياتك» بدون أسئلة');
        if (ll.review.isEmpty) problems.add('$id: بدون أسئلة مراجعة');
      }
    }
    return problems;
  }

  /// يقرأ ملفات الوحدات الموجودة. ملف ناقص أو تالف يُتجاهل (الدرس يشتغل عادي بدونه).
  static Future<LifeLibrary> load(AssetBundle bundle, {int units = 6}) async {
    final lessons = <String, LifeLesson>{};
    final maps = <int, UnitMap>{};
    for (var u = 1; u <= units; u++) {
      final path = assetFor(u);
      try {
        final text = await bundle.loadString(path, cache: false);
        final (map, ls) = parseUnit(jsonDecode(text) as Json, path);
        maps[map.unitId] = map;
        lessons.addAll(ls);
      } catch (e) {
        debugPrint('ما قدرنا نقرأ $path: $e');
      }
    }
    return LifeLibrary(lessons, maps);
  }
}
