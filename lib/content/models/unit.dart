import 'package:flutter/foundation.dart';

import 'json_read.dart';
import 'lesson.dart';
import 'question.dart';

/// وحدة كاملة من ملف `unitN_*.json`.
@immutable
class Unit {
  const Unit({
    required this.unitId,
    required this.titleAr,
    required this.titleEn,
    required this.description,
    required this.lessons,
    required this.unitTest,
  });

  final int unitId;
  final String titleAr;
  final String titleEn;
  final String description;
  final List<Lesson> lessons;
  final List<UnitTestQuestion> unitTest;

  Lesson? lessonById(String id) {
    for (final l in lessons) {
      if (l.id == id) return l;
    }
    return null;
  }

  factory Unit.fromJson(Json json, String path) {
    final unitId = req<int>(json, 'unit_id', path);
    final p = '$path(unit $unitId)';
    final unit = Unit(
      unitId: unitId,
      titleAr: reqString(json, 'title_ar', p),
      titleEn: reqString(json, 'title_en', p),
      description: reqString(json, 'description', p),
      // ترتيب الدروس = ترتيبها في الملف، ورقم العرض يُحسب منه (مو من الـ id).
      lessons: [
        for (final (i, l) in reqObjectList(json, 'lessons', p, Lesson.fromJson).indexed) l.withNumber(i + 1),
      ],
      unitTest: reqObjectList(json, 'unit_test', p, UnitTestQuestion.fromJson),
    );
    unit._validate(p);
    return unit;
  }

  void _validate(String p) {
    if (lessons.isEmpty) throw ContentFormatException('$p.lessons', 'الوحدة بدون دروس');
    final ids = <String>{};
    for (var i = 0; i < lessons.length; i++) {
      final l = lessons[i];
      if (!ids.add(l.id)) throw ContentFormatException('$p.lessons', 'id مكرر: ${l.id}');
      if (l.unitId != unitId) throw ContentFormatException('$p.lessons', '${l.id} مو من الوحدة $unitId');
    }
    for (var i = 0; i < unitTest.length; i++) {
      if (!ids.contains(unitTest[i].lessonId)) {
        throw ContentFormatException('$p.unit_test[$i].lesson_id', '${unitTest[i].lessonId} مو موجود في الوحدة');
      }
    }
  }
}
