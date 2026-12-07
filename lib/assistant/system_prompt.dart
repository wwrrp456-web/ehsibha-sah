import 'package:flutter/services.dart';

import '../content/content_repository.dart';

/// تعليمات النظام للمساعد، من `assets/content/README.md` نفسه (مصدر واحد،
/// الدستور VI): أول كتلة كود بعد «تعليمات النظام للمساعد:».
class SystemPrompt {
  const SystemPrompt(this.template);

  final String template;

  static const readmeAsset = 'assets/content/README.md';
  static const marker = 'تعليمات النظام للمساعد:';
  static const placeholders = [
    '{lesson_title}',
    '{lesson_explanation}',
    '{lesson_steps}',
    '{current_question}',
    '{user_answer}',
  ];

  static SystemPrompt parse(String readme) {
    final i = readme.indexOf(marker);
    if (i < 0) throw const FormatException('ما لقينا تعليمات النظام في README المحتوى');
    final start = readme.indexOf('```', i);
    if (start < 0) throw const FormatException('كتلة تعليمات النظام ناقصة');
    final bodyStart = readme.indexOf('\n', start) + 1;
    final end = readme.indexOf('```', bodyStart);
    if (end < 0) throw const FormatException('كتلة تعليمات النظام ناقصة');
    final t = readme.substring(bodyStart, end).trim();
    for (final p in placeholders) {
      if (!t.contains(p)) throw FormatException('تعليمات النظام ناقصها $p');
    }
    return SystemPrompt(t);
  }

  static Future<SystemPrompt> load(AssetBundle bundle) async => parse(await bundle.loadString(readmeAsset, cache: false));

  /// يعبّي القالب بسياق الدرس الحالي فقط: العنوان، الشرح، الخطوات، السؤال الحالي
  /// (بخياراته، بدون الجواب الصحيح)، وإجابة المتعلّم.
  String fill({Lesson? lesson, Exercise? exercise, String? userAnswer}) {
    final steps = lesson == null
        ? '—'
        : [for (var i = 0; i < lesson.steps.length; i++) '${i + 1}) ${lesson.steps[i]}'].join(' ');
    final question =
        exercise == null ? 'ما فيه سؤال محدد' : '${exercise.q} (الخيارات: ${exercise.choices.join('، ')})';
    return template
        .replaceAll('{lesson_title}', lesson?.titleAr ?? 'ما فيه درس مفتوح الحين')
        .replaceAll('{lesson_explanation}', lesson?.explanation ?? 'المتعلّم يسأل سؤال عام عن الرياضيات.')
        .replaceAll('{lesson_steps}', steps)
        .replaceAll('{current_question}', question)
        .replaceAll('{user_answer}', userAnswer ?? 'ما جاوب بعد');
  }
}
