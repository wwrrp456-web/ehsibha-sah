import 'package:flutter/foundation.dart';

import 'json_read.dart';
import 'question.dart';

/// اختبار تحديد المستوى من `placement_test.json`.
/// قاعدة الاحتساب (`scoring_rule`) منفّذة في ProgressionRules.placementStartUnit.
@immutable
class PlacementTest {
  const PlacementTest({
    required this.titleAr,
    required this.titleEn,
    required this.instructions,
    required this.scoringRule,
    required this.dontKnowLabel,
    required this.questions,
  });

  final String titleAr;
  final String titleEn;
  final String instructions;
  final String scoringRule;

  /// نص زر «ما أعرف».
  final String dontKnowLabel;
  final List<PlacementQuestion> questions;

  factory PlacementTest.fromJson(Json json, String path) => PlacementTest(
        titleAr: reqString(json, 'title_ar', path),
        titleEn: reqString(json, 'title_en', path),
        instructions: reqString(json, 'instructions', path),
        scoringRule: reqString(json, 'scoring_rule', path),
        dontKnowLabel: reqString(json, 'dont_know_label', path),
        questions: reqObjectList(json, 'questions', path, PlacementQuestion.fromJson),
      );
}
