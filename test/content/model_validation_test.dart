import 'package:ehsibha_sah/content/content_repository.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> lessonJson({String id = 'u1l1', Object? interactive = 'number_line', int answerIndex = 1}) => {
      'id': id,
      'title_ar': 'عنوان',
      'title_en': 'Title',
      'real_life': 'مثال',
      'explanation': 'شرح',
      'terms': [
        {'ar': 'عدد', 'en': 'Number'},
      ],
      'steps': ['خطوة'],
      'worked_example': {
        'problem': 'مسألة',
        'solution_steps': ['حل'],
        'answer': '1',
      },
      'where_used': 'في كل مكان',
      'interactive': interactive,
      'exercises': [
        {
          'q': 'سؤال',
          'choices': ['أ', 'ب', 'ج'],
          'answer_index': answerIndex,
          'hint': 'تلميح',
        },
      ],
    };

Map<String, dynamic> unitJson({List<Map<String, dynamic>>? lessons, String testLessonId = 'u1l1'}) => {
      'unit_id': 1,
      'title_ar': 'الأعداد',
      'title_en': 'Numbers',
      'description': 'وصف',
      'lessons': lessons ?? [lessonJson()],
      'unit_test': [
        {
          'q': 'س',
          'choices': ['1', '2'],
          'answer_index': 0,
          'lesson_id': testLessonId,
        },
      ],
    };

void main() {
  test('درس سليم يتحوّل صح', () {
    final l = Lesson.fromJson(lessonJson(), 't');
    expect(l.unitId, 1);
    expect(l.number, 1);
    expect(l.interactive, InteractiveType.numberLine);
    expect(l.exercises.single.correctChoice, 'ب');
    expect(l.exercises.single.isCorrect(1), isTrue);
  });

  test('answer_index خارج الخيارات يُرفض', () {
    expect(() => Lesson.fromJson(lessonJson(answerIndex: 3), 't'), throwsFormatException);
  });

  test('حقل ناقص يُرفض برسالة فيها المسار', () {
    final j = lessonJson();
    (j['exercises'] as List<dynamic>).first.remove('hint');
    expect(
      () => Lesson.fromJson(j, 'unit1'),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('exercises[0].hint'))),
    );
  });

  test('interactive غير معروف يُرفض، وnull مسموح', () {
    expect(() => Lesson.fromJson(lessonJson(interactive: 'laser'), 't'), throwsFormatException);
    expect(Lesson.fromJson(lessonJson(interactive: null), 't').interactive, isNull);
  });

  test('صيغة id غلط تُرفض', () {
    expect(() => Lesson.fromJson(lessonJson(id: 'lesson-1'), 't'), throwsFormatException);
  });

  test('lesson_id في اختبار الوحدة لازم يكون من دروسها', () {
    expect(() => Unit.fromJson(unitJson(testLessonId: 'u9l9'), 't'), throwsFormatException);
  });

  test('الدروس بدون تكرار ومن نفس الوحدة', () {
    expect(() => Unit.fromJson(unitJson(lessons: [lessonJson(), lessonJson()]), 't'), throwsFormatException);
    expect(() => Unit.fromJson(unitJson(lessons: [lessonJson(), lessonJson(id: 'u2l2')]), 't'), throwsFormatException);
  });

  test('ترتيب العرض من مكان الدرس في الملف، والـ id يبقى ثابت', () {
    final u = Unit.fromJson(unitJson(lessons: [lessonJson(), lessonJson(id: 'u1l3'), lessonJson(id: 'u1l2')]), 't');
    expect(u.lessons.map((l) => l.id), ['u1l1', 'u1l3', 'u1l2']);
    expect(u.lessons.map((l) => l.number), [1, 2, 3]);
  });
}
