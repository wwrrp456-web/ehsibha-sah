import 'package:flutter/foundation.dart';

import 'json_read.dart';

/// أساس مشترك لكل سؤال اختيار من متعدد في المحتوى.
/// `answer_index` يبدأ من 0 (حسب assets/content/README.md).
@immutable
abstract class ChoiceQuestion {
  const ChoiceQuestion({required this.q, required this.choices, required this.answerIndex});

  /// نص السؤال كما هو في JSON (حقل `q`).
  final String q;
  final List<String> choices;
  final int answerIndex;

  String get correctChoice => choices[answerIndex];
  bool isCorrect(int choiceIndex) => choiceIndex == answerIndex;

  static (String, List<String>, int) readCommon(Json json, String path) {
    final q = reqString(json, 'q', path);
    final choices = reqStringList(json, 'choices', path);
    if (choices.length < 2) throw ContentFormatException('$path.choices', 'أقل من خيارين');
    final answerIndex = req<int>(json, 'answer_index', path);
    if (answerIndex < 0 || answerIndex >= choices.length) {
      throw ContentFormatException('$path.answer_index', '$answerIndex خارج الخيارات (${choices.length})');
    }
    return (q, choices, answerIndex);
  }
}

/// تمرين بعد الدرس: `{q, choices[], answer_index, hint}`.
/// التلميح يظهر بعد أول خطأ، والجواب الصحيح بعد الثاني.
class Exercise extends ChoiceQuestion {
  const Exercise({required super.q, required super.choices, required super.answerIndex, required this.hint});

  final String hint;

  factory Exercise.fromJson(Json json, String path) {
    final (q, choices, answerIndex) = ChoiceQuestion.readCommon(json, path);
    return Exercise(q: q, choices: choices, answerIndex: answerIndex, hint: reqString(json, 'hint', path));
  }
}

/// سؤال اختبار نهاية الوحدة: `{q, choices[], answer_index, lesson_id}`.
/// `lesson_id` هو الدرس اللي يرجع له المتعلّم إذا أخطأ (نقطة ضعف).
class UnitTestQuestion extends ChoiceQuestion {
  const UnitTestQuestion({required super.q, required super.choices, required super.answerIndex, required this.lessonId});

  final String lessonId;

  factory UnitTestQuestion.fromJson(Json json, String path) {
    final (q, choices, answerIndex) = ChoiceQuestion.readCommon(json, path);
    return UnitTestQuestion(
      q: q,
      choices: choices,
      answerIndex: answerIndex,
      lessonId: reqString(json, 'lesson_id', path),
    );
  }
}

/// سؤال اختبار تحديد المستوى: `{unit_id, q, choices[], answer_index}`.
class PlacementQuestion extends ChoiceQuestion {
  const PlacementQuestion({required super.q, required super.choices, required super.answerIndex, required this.unitId});

  final int unitId;

  factory PlacementQuestion.fromJson(Json json, String path) {
    final (q, choices, answerIndex) = ChoiceQuestion.readCommon(json, path);
    return PlacementQuestion(q: q, choices: choices, answerIndex: answerIndex, unitId: req<int>(json, 'unit_id', path));
  }
}
