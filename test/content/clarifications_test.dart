import 'package:ehsibha_sah/content/clarifications.dart';
import 'package:ehsibha_sah/content/content_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ContentLibrary lib;
  late Clarifications all;
  setUpAll(() async {
    lib = await ContentRepository(rootBundle).load();
    all = await Clarifications.load(rootBundle);
  });

  test('ملف التوضيحات يتحمّل كامل: 57 توضيح في 45 درس', () {
    expect(all.count, 57);
    expect(all.lessonIds.length, 45);
  });

  test('كل توضيح يشير لدرس وموضع موجودين في المحتوى', () {
    expect(all.problemsAgainst(lib), isEmpty);
  });

  test('u1l2 (حالة سعيد): توضيحين بأولوية عالية على الشرح', () {
    final c = all.at('u1l2', ClarificationAnchor.explanation);
    expect(c.length, greaterThanOrEqualTo(2));
    expect(c.first.isHigh, isTrue);
    expect(c.first.body, contains('5 - (-3)'));
  });

  test('الفلترة برقم الموضع', () {
    for (final id in all.lessonIds) {
      for (final c in all.forLesson(id)) {
        if (c.anchorIndex == null) continue;
        expect(all.at(id, c.anchor, c.anchorIndex), contains(c));
      }
    }
  });

  test('ملف تالف ← فاضي بدون ما يكسر', () {
    expect(() => Clarifications.fromJson({'lessons': 5}), throwsFormatException);
    expect(Clarifications.empty.count, 0);
  });
}
