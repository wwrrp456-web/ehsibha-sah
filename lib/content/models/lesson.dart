import 'package:flutter/foundation.dart';

import 'json_read.dart';
import 'question.dart';

/// بطاقة مصطلح: `{ar, en}` — تُعرض «المصطلح (English)».
@immutable
class Term {
  const Term({required this.ar, required this.en});

  final String ar;
  final String en;

  factory Term.fromJson(Json json, String path) =>
      Term(ar: reqString(json, 'ar', path), en: reqString(json, 'en', path));
}

/// المثال المحلول: `{problem, solution_steps[], answer}` — يُعرض خطوة خطوة.
@immutable
class WorkedExample {
  const WorkedExample({required this.problem, required this.solutionSteps, required this.answer});

  final String problem;
  final List<String> solutionSteps;
  final String answer;

  factory WorkedExample.fromJson(Json json, String path) => WorkedExample(
        problem: reqString(json, 'problem', path),
        solutionSteps: reqStringList(json, 'solution_steps', path),
        answer: reqString(json, 'answer', path),
      );
}

/// قيم الحقل `interactive` (جدول «الرسوم التفاعلية» في دليل المحتوى).
enum InteractiveType {
  numberLine('number_line'),
  fractionBar('fraction_bar'),
  balanceScale('balance_scale'),
  shapeArea('shape_area'),
  angle('angle'),
  rightTriangle('right_triangle'),
  coordinatePlane('coordinate_plane'),
  barChart('bar_chart'),
  probabilitySpinner('probability_spinner'),
  functionGraph('function_graph');

  const InteractiveType(this.jsonValue);
  final String jsonValue;

  static InteractiveType? fromJson(Object? value, String path) {
    if (value == null) return null;
    for (final t in values) {
      if (t.jsonValue == value) return t;
    }
    throw ContentFormatException(path, 'نوع رسم تفاعلي غير معروف: $value');
  }
}

/// بطاقات شاشة الدرس بالترتيب المحدد في دليل المحتوى.
enum LessonCard { realLife, explanation, interactive, steps, workedExample, whereUsed, exercises }

/// درس واحد. `id` مثل "u3l5" وهو مفتاح حفظ التقدّم.
@immutable
class Lesson {
  const Lesson({
    required this.id,
    required this.unitId,
    required this.number,
    required this.titleAr,
    required this.titleEn,
    required this.realLife,
    required this.explanation,
    required this.terms,
    required this.steps,
    required this.workedExample,
    required this.whereUsed,
    required this.interactive,
    required this.exercises,
  });

  final String id;

  /// رقم الوحدة (من `id`: u3l5 ← 3).
  final int unitId;

  /// رقم الدرس في ترتيب العرض داخل الوحدة (1، 2، ...)، حسب مكانه في ملف الوحدة.
  /// مو بالضرورة نفس الرقم اللي في `id`: لو انتقل درس لمكان أوضح للمتعلّم،
  /// يبقى `id` ثابت عشان التقدّم المحفوظ ما يضيع، ويتغيّر رقم العرض بس.
  final int number;

  final String titleAr;
  final String titleEn;
  final String realLife;
  final String explanation;
  final List<Term> terms;
  final List<String> steps;
  final WorkedExample workedExample;
  final String whereUsed;
  final InteractiveType? interactive;
  final List<Exercise> exercises;

  static final _idPattern = RegExp(r'^u(\d+)l(\d+)$');

  /// البطاقات اللي تُعرض: 7، أو 6 إذا `interactive` = null.
  List<LessonCard> get cards => [
        for (final c in LessonCard.values)
          if (c != LessonCard.interactive || interactive != null) c,
      ];

  factory Lesson.fromJson(Json json, String path) {
    final id = reqString(json, 'id', path);
    final m = _idPattern.firstMatch(id);
    if (m == null) throw ContentFormatException('$path.id', 'صيغة غير متوقعة: $id');
    final p = '$path($id)';
    final hasInteractive = json.containsKey('interactive');
    if (!hasInteractive) throw ContentFormatException('$p.interactive', 'الحقل ناقص (null مسموح)');
    return Lesson(
      id: id,
      unitId: int.parse(m.group(1)!),
      number: int.parse(m.group(2)!),
      titleAr: reqString(json, 'title_ar', p),
      titleEn: reqString(json, 'title_en', p),
      realLife: reqString(json, 'real_life', p),
      explanation: reqString(json, 'explanation', p),
      terms: reqObjectList(json, 'terms', p, Term.fromJson),
      steps: reqStringList(json, 'steps', p),
      workedExample: WorkedExample.fromJson(req<Json>(json, 'worked_example', p), '$p.worked_example'),
      whereUsed: reqString(json, 'where_used', p),
      interactive: InteractiveType.fromJson(json['interactive'], '$p.interactive'),
      exercises: reqObjectList(json, 'exercises', p, Exercise.fromJson),
    );
  }

  /// نفس الدرس برقم عرض ثاني (تستخدمه الوحدة بعد ما تقرأ الدروس بالترتيب).
  Lesson withNumber(int n) => n == number
      ? this
      : Lesson(
          id: id,
          unitId: unitId,
          number: n,
          titleAr: titleAr,
          titleEn: titleEn,
          realLife: realLife,
          explanation: explanation,
          terms: terms,
          steps: steps,
          workedExample: workedExample,
          whereUsed: whereUsed,
          interactive: interactive,
          exercises: exercises,
        );
}
