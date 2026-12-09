import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'life_content.dart';
import 'models/json_read.dart';

/// «صندوق الحيل»: حيل جدول الضرب والقسمة (assets/tricks/tricks.json).
/// ملف منفصل عن المحتوى الأصلي، مفتوح دايماً وما يقفل أي شي.
/// البنية: docs/content-review/tricks-schema.md
@immutable
class TrickGroup {
  const TrickGroup({required this.id, required this.title, required this.term});

  final String id;
  final String title;
  final String term;

  factory TrickGroup.fromJson(Json j, String path) =>
      TrickGroup(id: reqString(j, 'id', path), title: reqString(j, 'title', path), term: reqString(j, 'term', path));
}

@immutable
class Trick {
  const Trick({
    required this.id,
    required this.group,
    required this.title,
    required this.tagline,
    required this.saffour,
    required this.why,
    required this.steps,
    required this.tip,
    required this.coversTables,
    required this.coversFacts,
    required this.questions,
    this.term,
  });

  final String id;

  /// multiply أو divide.
  final String group;
  final String title;

  /// المصطلح بالعربي والإنجليزي، لو للحيلة اسم رياضي.
  final String? term;
  final String tagline;

  /// جملة صفّور اللي يقدّم فيها الحيلة.
  final String saffour;

  /// شرح معيار: ليش الحيلة تشتغل.
  final String why;

  /// المثال خطوة خطوة.
  final List<String> steps;

  /// «انتبه» أو طريقة ثانية.
  final String tip;

  /// الجداول اللي تغطيها الحيلة في «جدولك» (مثلاً [2, 4, 8]).
  final List<int> coversTables;

  /// حقائق بعينها تغطيها الحيلة (مثلاً [[7, 8]]).
  final List<(int, int)> coversFacts;

  /// 3 أسئلة سريعة (نفس شكل «من حياتك»: تلميح بعد أول غلطة وشرح بعد الإجابة).
  final List<LifeQuestion> questions;

  /// الخانات اللي تتلوّن في جدول 10×10 لما تخلص الحيلة (الاتجاهين).
  Set<(int, int)> get coveredCells => {
        for (final n in coversTables)
          for (var k = 1; k <= TricksLibrary.gridSize; k++) ...[(n, k), (k, n)],
        for (final (a, b) in coversFacts) ...[(a, b), (b, a)],
      }..removeWhere((c) => c.$1 > TricksLibrary.gridSize || c.$2 > TricksLibrary.gridSize);

  factory Trick.fromJson(Json j, String path) {
    final term = j['term'];
    final facts = j['covers_facts'];
    return Trick(
      id: reqString(j, 'id', path),
      group: reqString(j, 'group', path),
      title: reqString(j, 'title', path),
      term: term is String && term.trim().isNotEmpty ? term : null,
      tagline: reqString(j, 'tagline', path),
      saffour: reqString(j, 'saffour', path),
      why: reqString(j, 'why', path),
      steps: reqStringList(j, 'steps', path),
      tip: reqString(j, 'tip', path),
      coversTables: (req<List<dynamic>>(j, 'covers_tables', path)).cast<int>(),
      coversFacts: [
        for (final f in (facts as List<dynamic>? ?? const []))
          ((f as List<dynamic>)[0] as int, f[1] as int),
      ],
      questions: reqObjectList(j, 'questions', path, LifeQuestion.fromJson),
    );
  }
}

@immutable
class TricksLibrary {
  const TricksLibrary({
    required this.title,
    required this.subtitle,
    required this.intro,
    required this.groups,
    required this.tricks,
  });

  static const asset = 'assets/tricks/tricks.json';
  static const gridSize = 10;
  static const empty = TricksLibrary(title: 'صندوق الحيل', subtitle: '', intro: '', groups: [], tricks: []);

  /// حيلة التبديل: لما تخلص، الحقائق المقلوبة تنحسب وحدة.
  static const commutativeId = 't1';

  final String title;
  final String subtitle;
  final String intro;
  final List<TrickGroup> groups;
  final List<Trick> tricks;

  bool get isEmpty => tricks.isEmpty;

  Trick? trick(String id) {
    for (final t in tricks) {
      if (t.id == id) return t;
    }
    return null;
  }

  List<Trick> inGroup(String groupId) => [for (final t in tricks) if (t.group == groupId) t];

  /// الحيلة اللي بعد [id] بالترتيب (null لو هي الأخيرة).
  Trick? after(String id) {
    final i = tricks.indexWhere((t) => t.id == id);
    return i < 0 || i + 1 >= tricks.length ? null : tricks[i + 1];
  }

  /// الخانات الملوّنة في «جدولك» حسب الحيل المكتملة.
  Set<(int, int)> coveredBy(Iterable<String> doneIds) => {
        for (final id in doneIds) ...?trick(id)?.coveredCells,
      };

  /// كم حقيقة باقية تحتاج حفظ. بعد حيلة التبديل: 3 × 7 و7 × 3 تنحسب وحدة.
  static int remainingFacts(Set<(int, int)> covered, {required bool commutative}) {
    var n = 0;
    for (var a = 1; a <= gridSize; a++) {
      for (var b = commutative ? a : 1; b <= gridSize; b++) {
        if (!covered.contains((a, b))) n++;
      }
    }
    return n;
  }

  /// الحيلة اللي تساعد في حقيقة ضرب (للتحدي السريع): الحقائق العنيدة أول، ثم الجداول.
  Trick? helperFor(int a, int b) {
    for (final t in tricks) {
      if (t.coversFacts.any((f) => (f.$1 == a && f.$2 == b) || (f.$1 == b && f.$2 == a))) return t;
    }
    // الجدول الأسهل أول: 10 و1، ثم 5، ثم 2، ثم 9...
    const ease = [10, 1, 2, 5, 9, 4, 3, 8, 6, 7];
    for (final n in ease) {
      if (a != n && b != n) continue;
      for (final t in tricks) {
        if (t.coversTables.contains(n)) return t;
      }
    }
    return null;
  }

  factory TricksLibrary.fromJson(Json j, String path) => TricksLibrary(
        title: reqString(j, 'title', path),
        subtitle: reqString(j, 'subtitle', path),
        intro: reqString(j, 'intro', path),
        groups: reqObjectList(j, 'groups', path, TrickGroup.fromJson),
        tricks: reqObjectList(j, 'tricks', path, Trick.fromJson),
      );

  /// لو الملف ناقص أو تالف: صندوق فاضي (باقي التطبيق يشتغل عادي).
  static Future<TricksLibrary> load(AssetBundle bundle) async {
    try {
      final text = await bundle.loadString(asset, cache: false);
      return TricksLibrary.fromJson(jsonDecode(text) as Json, asset);
    } catch (e) {
      debugPrint('ما قدرنا نقرأ $asset: $e');
      return empty;
    }
  }
}

/// سؤال في «التحدي السريع»: يتولّد بالحساب، فجوابه صح دايماً.
@immutable
class ChallengeQuestion extends LifeQuestion {
  const ChallengeQuestion({
    required super.q,
    required super.choices,
    required super.answerIndex,
    required super.explain,
    this.trickId,
  });

  /// الحيلة اللي تساعد فيه (يقدر يفتحها بعد الإجابة).
  final String? trickId;
}

/// يولّد أسئلة التحدي: ضرب من 2 إلى 10 (أغلبها) وقسمة كعكس الضرب.
class TricksChallenge {
  TricksChallenge(this.library, {math.Random? random}) : _r = random ?? math.Random();

  final TricksLibrary library;
  final math.Random _r;

  static const length = 10;
  static const divisions = 3;

  List<ChallengeQuestion> generate() {
    final seen = <String>{};
    final out = <ChallengeQuestion>[];
    while (out.length < length) {
      final a = 2 + _r.nextInt(9);
      final b = 2 + _r.nextInt(9);
      final divide = out.length >= length - divisions;
      final key = divide ? '${a * b}÷$a' : '${math.min(a, b)}×${math.max(a, b)}';
      if (!seen.add(key)) continue;
      out.add(divide ? _division(a, b) : _multiplication(a, b));
    }
    // القسمة تتوزع بين الضرب بدل ما تكون كلها آخر شي.
    out.shuffle(_r);
    return out;
  }

  ChallengeQuestion _multiplication(int a, int b) {
    final answer = a * b;
    final helper = library.helperFor(a, b);
    final (choices, index) = _choices(answer, [a * (b + 1), a * (b - 1), (a + 1) * b, (a - 1) * b, answer + 10, answer - 10]);
    return ChallengeQuestion(
      q: 'كم $a × $b؟',
      choices: choices,
      answerIndex: index,
      explain: helper == null ? '$a × $b = $answer' : '$a × $b = $answer. الحيلة: ${helper.title}',
      trickId: helper?.id,
    );
  }

  ChallengeQuestion _division(int a, int b) {
    final total = a * b;
    final (choices, index) = _choices(b, [b + 1, b - 1, b + 2, a == b ? b - 2 : a]);
    return ChallengeQuestion(
      q: 'كم $total ÷ $a؟',
      choices: choices,
      answerIndex: index,
      explain: 'اسأل الضرب: $a × $b = $total، إذن $total ÷ $a = $b',
      trickId: library.tricks.any((t) => t.id == 't10') ? 't10' : null,
    );
  }

  /// 4 خيارات: الجواب + 3 أجوبة غلط قريبة (موجبة ومختلفة).
  (List<String>, int) _choices(int answer, List<int> near) {
    final wrong = <int>{};
    for (final n in near..shuffle(_r)) {
      if (n > 0 && n != answer) wrong.add(n);
      if (wrong.length == 3) break;
    }
    var k = 1;
    while (wrong.length < 3) {
      final n = answer + k;
      if (n > 0 && n != answer) wrong.add(n);
      k = k > 0 ? -k : -k + 1;
    }
    final all = [answer, ...wrong]..shuffle(_r);
    return ([for (final n in all) '$n'], all.indexOf(answer));
  }
}
