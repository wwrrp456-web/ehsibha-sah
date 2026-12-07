import 'package:flutter/foundation.dart';

/// نوع المكان اللي انكتب عنه البلاغ.
enum ReportKind { lesson, exercise, unitTest, placement }

/// بلاغ خطأ محلي: وين (الدرس + رقم السؤال) وملاحظة المتعلّم وتاريخها.
/// ما يروح لأي سيرفر؛ يُصدَّر ويُشارك يدوياً (الدستور IV).
@immutable
class Report {
  const Report({
    required this.id,
    required this.kind,
    required this.lessonId,
    this.questionIndex,
    required this.note,
    required this.date,
  });

  /// معرّف فريد (طابع الوقت بالميكروثانية).
  final String id;
  final ReportKind kind;

  /// رقم الدرس مثل u1l2 (أو "placement" لاختبار تحديد المستوى).
  final String lessonId;

  /// رقم السؤال/التمرين من 0، أو null لو البلاغ على الدرس كله.
  final int? questionIndex;
  final String note;

  /// ISO 8601.
  final String date;

  /// وصف مختصر للمكان بالعربي.
  String get where {
    final q = questionIndex == null ? '' : ' · السؤال ${questionIndex! + 1}';
    return switch (kind) {
      ReportKind.placement => 'تحديد المستوى$q',
      ReportKind.unitTest => 'اختبار $lessonId$q',
      _ => '$lessonId$q',
    };
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'lesson_id': lessonId,
        'question_index': questionIndex,
        'note': note,
        'date': date,
      };

  /// يرمي FormatException لو ناقص أو غلط.
  factory Report.fromJson(Map<String, dynamic> j) {
    try {
      return Report(
        id: j['id'] as String,
        kind: ReportKind.values.firstWhere((k) => k.name == j['kind'], orElse: () => ReportKind.lesson),
        lessonId: j['lesson_id'] as String,
        questionIndex: j['question_index'] as int?,
        note: j['note'] as String,
        date: j['date'] as String,
      );
    } on TypeError catch (e) {
      throw FormatException('بلاغ تالف: $e');
    }
  }
}

/// نص كل البلاغات للمشاركة (قابل للقراءة).
String reportsAsText(List<Report> reports) => reports
    .map((r) => '[${r.date.substring(0, 10)}] ${r.where}\n${r.note}')
    .join('\n\n---\n\n');
