import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'models/json_read.dart';
import 'models/lesson.dart';
import 'models/placement_test.dart';
import 'models/unit.dart';

export 'models/lesson.dart';
export 'models/placement_test.dart';
export 'models/question.dart';
export 'models/unit.dart';

/// كل محتوى التطبيق بعد التحميل. يُقرأ مرة وحدة ويبقى في الذاكرة
/// (حوالي 250KB نص، فما يحتاج تحميل كسول).
@immutable
class ContentLibrary {
  ContentLibrary({required List<Unit> units, required this.placementTest})
      : units = List.unmodifiable(units),
        _lessons = {for (final u in units) for (final l in u.lessons) l.id: l} {
    _validate();
  }

  /// الوحدات مرتبة حسب `unit_id`.
  final List<Unit> units;
  final PlacementTest placementTest;
  final Map<String, Lesson> _lessons;

  Lesson? lesson(String id) => _lessons[id];
  Iterable<Lesson> get allLessons => _lessons.values;

  Unit? unit(int unitId) {
    for (final u in units) {
      if (u.unitId == unitId) return u;
    }
    return null;
  }

  int get lessonCount => _lessons.length;
  int get exerciseCount => units.fold(0, (s, u) => s + u.lessons.fold(0, (s, l) => s + l.exercises.length));
  int get unitTestQuestionCount => units.fold(0, (s, u) => s + u.unitTest.length);

  void _validate() {
    for (var i = 0; i < units.length; i++) {
      if (units[i].unitId != i + 1) {
        throw ContentFormatException('units', 'الوحدات مو بالترتيب: المتوقع ${i + 1} ولقينا ${units[i].unitId}');
      }
    }
    final total = units.fold(0, (s, u) => s + u.lessons.length);
    if (total != _lessons.length) throw ContentFormatException('lessons', 'فيه id درس مكرر بين الوحدات');
    for (final q in placementTest.questions) {
      if (unit(q.unitId) == null) throw ContentFormatException('placement_test', 'unit_id ${q.unitId} غير موجود');
    }
  }
}

/// يقرأ ملفات `assets/content/*.json` كما هي (الدستور، المبدأ I).
class ContentRepository {
  ContentRepository(this._bundle);

  final AssetBundle _bundle;

  static const contentDir = 'assets/content';
  static const placementFile = '$contentDir/placement_test.json';

  /// بالترتيب. لو أضفنا وحدة، تنضاف هنا وفي pubspec.yaml.
  static const unitFiles = [
    '$contentDir/unit1_numbers.json',
    '$contentDir/unit2_fractions.json',
    '$contentDir/unit3_algebra.json',
    '$contentDir/unit4_geometry.json',
    '$contentDir/unit5_statistics.json',
    '$contentDir/unit6_functions.json',
  ];

  Future<ContentLibrary> load() async {
    final unitsFuture = Future.wait(unitFiles.map((f) async => Unit.fromJson(await _readJson(f), f)));
    final placementJson = await _readJson(placementFile);
    final units = await unitsFuture;
    return ContentLibrary(
      units: units,
      placementTest: PlacementTest.fromJson(placementJson, placementFile),
    );
  }

  Future<Json> _readJson(String path) async {
    final text = await _bundle.loadString(path, cache: false);
    final decoded = jsonDecode(text);
    if (decoded is! Json) throw ContentFormatException(path, 'المتوقع object في أعلى الملف');
    return decoded;
  }
}
