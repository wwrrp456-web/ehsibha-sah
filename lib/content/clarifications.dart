import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'content_repository.dart';
import 'models/json_read.dart';

/// الجزء اللي يوضّحه التوضيح (docs/content-review/clarifications-schema.md).
enum ClarificationAnchor {
  explanation,
  terms,
  steps,
  workedExample,
  exercise,
  unitTest;

  static ClarificationAnchor parse(String raw, String path) => switch (raw) {
        'explanation' => explanation,
        'terms' => terms,
        'steps' => steps,
        'worked_example' => workedExample,
        'exercise' => exercise,
        'unit_test' => unitTest,
        _ => throw ContentFormatException(path, 'anchor غير معروف: $raw'),
      };
}

/// توضيح من معيار لموضع في الدرس فيه قاعدة بدون سبب أو قفزة (ملف منفصل،
/// المحتوى الأصلي ما ينلمس).
@immutable
class Clarification {
  const Clarification({
    required this.id,
    required this.lessonId,
    required this.anchor,
    required this.anchorIndex,
    required this.kind,
    required this.priority,
    required this.title,
    required this.body,
    required this.example,
  });

  final String id;
  final String lessonId;
  final ClarificationAnchor anchor;
  final int? anchorIndex;
  final String kind;
  final String priority;
  final String title;
  final String body;
  final String example;

  bool get isHigh => priority == 'high';

  factory Clarification.fromJson(Json j, String lessonId, String path) {
    final idx = j['anchor_index'];
    if (idx != null && idx is! int) throw ContentFormatException('$path.anchor_index', 'لازم رقم أو null');
    return Clarification(
      id: reqString(j, 'id', path),
      lessonId: lessonId,
      anchor: ClarificationAnchor.parse(reqString(j, 'anchor', path), '$path.anchor'),
      anchorIndex: idx as int?,
      kind: reqString(j, 'kind', path),
      priority: reqString(j, 'priority', path),
      title: reqString(j, 'title', path),
      body: reqString(j, 'body', path),
      example: reqString(j, 'example', path),
    );
  }
}

/// كل التوضيحات، مفهرسة بالدرس.
@immutable
class Clarifications {
  const Clarifications(this._byLesson);

  static const empty = Clarifications({});
  static const asset = 'assets/clarifications/clarifications.json';

  final Map<String, List<Clarification>> _byLesson;

  int get count => _byLesson.values.fold(0, (s, l) => s + l.length);
  Iterable<String> get lessonIds => _byLesson.keys;
  List<Clarification> forLesson(String lessonId) => _byLesson[lessonId] ?? const [];

  /// توضيحات موضع معيّن. [index] null ← كل اللي على هذا الـ anchor.
  List<Clarification> at(String lessonId, ClarificationAnchor anchor, [int? index]) => [
        for (final c in forLesson(lessonId))
          if (c.anchor == anchor && (index == null || c.anchorIndex == index)) c,
      ];

  factory Clarifications.fromJson(Json json) {
    const path = Clarifications.asset;
    final lessons = req<Map<String, dynamic>>(json, 'lessons', path);
    return Clarifications({
      for (final e in lessons.entries)
        e.key: [
          for (final (i, c) in (e.value as List).indexed)
            Clarification.fromJson(c as Json, e.key, '$path.lessons.${e.key}[$i]'),
        ],
    });
  }

  /// يتأكد إن كل توضيح يشير لدرس وموضع موجود فعلاً. يرجّع قائمة المشاكل (فاضية = تمام).
  List<String> problemsAgainst(ContentLibrary content) {
    final problems = <String>[];
    for (final id in lessonIds) {
      final lesson = content.lesson(id);
      if (lesson == null) {
        problems.add('$id: درس غير موجود');
        continue;
      }
      final unit = content.unit(lesson.unitId)!;
      for (final c in forLesson(id)) {
        final i = c.anchorIndex;
        final max = switch (c.anchor) {
          ClarificationAnchor.explanation => null,
          ClarificationAnchor.terms => lesson.terms.length,
          ClarificationAnchor.steps => lesson.steps.length,
          ClarificationAnchor.workedExample => lesson.workedExample.solutionSteps.length,
          ClarificationAnchor.exercise => lesson.exercises.length,
          ClarificationAnchor.unitTest => unit.unitTest.length,
        };
        if (max == null) continue;
        if (i == null || i < 0 || i >= max) problems.add('${c.id}: anchor_index $i خارج المدى ($max)');
        if (c.anchor == ClarificationAnchor.unitTest && i != null && i < max && unit.unitTest[i].lessonId != id) {
          problems.add('${c.id}: سؤال الاختبار $i مو تابع للدرس $id');
        }
      }
    }
    return problems;
  }

  /// يقرأ الملف. لو ناقص أو تالف يرجع فاضي (الدرس يشتغل عادي بدون بطاقات).
  static Future<Clarifications> load(AssetBundle bundle) async {
    try {
      final text = await bundle.loadString(asset, cache: false);
      return Clarifications.fromJson(jsonDecode(text) as Json);
    } catch (e) {
      debugPrint('ما قدرنا نقرأ التوضيحات: $e');
      return empty;
    }
  }
}
