import 'dart:math' as math;

import 'package:ehsibha_sah/features/interactive/angle.dart';
import 'package:ehsibha_sah/features/interactive/balance_scale.dart';
import 'package:ehsibha_sah/features/interactive/bar_chart.dart';
import 'package:ehsibha_sah/features/interactive/coordinate_plane.dart';
import 'package:ehsibha_sah/features/interactive/fraction_bar.dart';
import 'package:ehsibha_sah/features/interactive/function_graph.dart';
import 'package:ehsibha_sah/features/interactive/plane_canvas.dart';
import 'package:ehsibha_sah/features/interactive/probability_spinner.dart';
import 'package:ehsibha_sah/features/interactive/right_triangle.dart';
import 'package:ehsibha_sah/features/interactive/shape_area.dart';
import 'package:flutter/painting.dart' show Size, Offset;
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('fraction_bar', () {
    test('الأوضاع حسب الدرس', () {
      expect(FractionMode.forLesson('u2l1'), FractionMode.concept);
      expect(FractionMode.forLesson('u2l2'), FractionMode.simplify);
      expect(FractionMode.forLesson('u2l3'), FractionMode.addSub);
      expect(FractionMode.forLesson('u2l4'), FractionMode.mulDiv);
      expect(FractionMode.forLesson('u2l6'), FractionMode.convert);
    });

    test('العدد الكسري والتبسيط', () {
      expect(FractionMath.mixed(11, 4), '2 3/4');
      expect(FractionMath.mixed(8, 4), '2');
      expect(FractionMath.mixed(3, 4), '3/4');
      expect(FractionMath.conceptEquation(11, 4), '11/4 = 2 3/4');
      expect(FractionMath.simplifyEquation(18, 24), '18/24 = 3/4');
      expect(FractionMath.simplifySentence(5, 7), contains('ما يتبسّط'));
    });

    test('الجمع والطرح بمقام مشترك', () {
      expect(FractionMath.lcm(2, 3), 6);
      expect(FractionMath.addSubEquation(1, 2, 1, 3, true), '1/2 + 1/3 = 3/6 + 2/6 = 5/6');
      expect(FractionMath.addSubEquation(3, 4, 1, 4, false), '3/4 - 1/4 = 3/4 - 1/4 = 2/4 = 1/2');
    });

    test('الضرب والقسمة', () {
      expect(FractionMath.mulEquation(1, 2, 3, 4), '1/2 × 3/4 = 3/8');
      expect(FractionMath.mulEquation(1, 2, 2, 3), '1/2 × 2/3 = 2/6 = 1/3');
      expect(FractionMath.divEquation(3, 3, 4), '3 ÷ 3/4 = 3 × 4/3 = 4');
    });

    test('التحويل لعشري ونسبة', () {
      expect(FractionMath.convertEquation(2, 5), '2/5 = 0.4 = 40%');
      expect(FractionMath.convertEquation(1, 3), '1/3 ≈ 0.333 ≈ 33.3%');
    });

    test('صفوف الشريط', () {
      expect(FractionMath.rows(4, [3]), [
        [1, 1, 1, 0]
      ]);
      expect(FractionMath.rows(4, [3, 2]), [
        [1, 1, 1, 2],
        [2, 0, 0, 0]
      ]);
      expect(FractionMath.rows(4, [9]).length, 3);
    });
  });

  group('balance_scale', () {
    final eq = BalanceMath.presets['u3l4']![0]; // x + 12 = 50
    test('الحل والميلان', () {
      expect(BalanceMath.solution(eq), 38);
      expect(BalanceMath.solution(BalanceMath.presets['u3l5']![0]), 12);
      expect(BalanceMath.relation(eq, 10), '22 < 50');
      expect(BalanceMath.heavier(eq, 10), 1);
      expect(BalanceMath.heavier(eq, 60), -1);
      expect(BalanceMath.beamAngle(eq, 38), 0);
      expect(BalanceMath.beamAngle(eq, 10), lessThan(0));
      expect(BalanceMath.sentence(eq, 38), 'الميزان متعادل! x = 38 هو الحل.');
      expect(BalanceMath.sentence(eq, 10), contains('تكبّر'));
    });

    test('المتغير في الطرفين: حل كسري', () {
      final e = BalanceMath.presets['u3l6']![0]; // 200 + 50m = 80m
      expect(BalanceMath.solution(e), isNull);
      expect(BalanceMath.exactSolution(e), closeTo(6.667, 0.001));
      expect(BalanceMath.sentence(e, 6), contains('بين 6 و7'));
      expect(BalanceMath.solution(BalanceMath.presets['u3l6']![1]), 3);
    });

    test('كل الأمثلة المعدّة تتعادل عند حلها الصحيح', () {
      for (final list in BalanceMath.presets.values) {
        for (final e in list) {
          final s = BalanceMath.solution(e);
          if (s != null) expect(BalanceMath.lhs(e, s), BalanceMath.rhs(e, s), reason: e.text);
        }
      }
    });
  });

  group('shape_area', () {
    test('الأوضاع حسب الدرس', () {
      expect(ShapeMode.forLesson('u1l6'), ShapeMode.sqrt);
      expect(ShapeMode.forLesson('u3l3'), ShapeMode.distribute);
      expect(ShapeMode.forLesson('u4l4'), ShapeMode.perimeterArea);
      expect(ShapeMode.forLesson('u4l5'), ShapeMode.circle);
      expect(ShapeMode.forLesson('u4l8'), ShapeMode.volume);
    });

    test('الجذر والتوزيع والمحيط', () {
      expect(ShapeMath.sqrtEquation(4), '√16 = 4');
      expect(ShapeMath.distributeEquation(3, 4, 2), '3(4 + 2) = 12 + 6 = 18');
      expect(ShapeMath.perimeterAreaEquation(12, 8), '2(12 + 8) = 40  |  12 × 8 = 96');
    });

    test('الدائرة والحجم', () {
      expect(ShapeMath.circleEquation(35), 'C = 2 × 3.14 × 35 = 219.8');
      expect(ShapeMath.circleArea(35), closeTo(3846.5, 0.001));
      expect(ShapeMath.volumeEquation(2, 1, 0.5), '2 × 1 × 0.5 = 1');
      expect(ShapeMath.volumeSentence(2, 1, 0.5), contains('1000 لتر'));
    });
  });

  group('angle', () {
    test('زاويتان على مستقيم', () {
      expect(AngleMath.straightEquation(125), '125° + 55° = 180°');
      expect(AngleMath.classify(125), 'منفرجة');
      expect(AngleMath.classify(90), 'قائمة');
      expect(AngleMath.classify(30), 'حادة');
      expect(AngleMath.classify(180), 'مستقيمة');
    });

    test('المثلث', () {
      expect(AngleMath.third(50, 70), 60);
      expect(AngleMath.triangleEquation(50, 70), '50° + 70° + 60° = 180°');
      expect(AngleMath.triangleKind(50, 70), 'حاد الزوايا ومختلف الأضلاع');
      expect(AngleMath.triangleKind(60, 60), contains('متساوي الأضلاع'));
      expect(AngleMath.triangleKind(90, 45), contains('قائم'));
      expect(AngleMath.maxSecond(50), 120);
      expect(AngleMath.maxSecond(165), 10);
    });

    test('المضلع المنتظم', () {
      expect(AngleMath.polygonEquation(6), '(6 - 2) × 180° = 720°');
      expect(AngleMath.interior(6), 120);
      expect(AngleMath.triangleCount(6), 4);
      expect(AngleMath.polygonSentence(6), contains('120'));
    });
  });

  group('right_triangle', () {
    test('الوتر والثلاثيات', () {
      expect(PythagorasMath.hypotenuse(3, 4), 5);
      expect(PythagorasMath.isTriple(3, 4), isTrue);
      expect(PythagorasMath.isTriple(1, 1), isFalse);
      expect(PythagorasMath.hypotenuseEquation(3, 4), '3² + 4² = 9 + 16 = 25');
      expect(PythagorasMath.hypotenuseSentence(3, 4), contains('ثلاثية'));
      expect(PythagorasMath.hypotenuseSentence(1, 1), contains('≈ 1.41'));
    });

    test('الضلع الناقص (السلّم 5 م)', () {
      expect(PythagorasMath.leg(5, 3), 4);
      expect(PythagorasMath.legEquation(5, 3), '5² - 3² = 25 - 9 = 16');
      expect(PythagorasMath.legSentence(5, 3), contains('= 4'));
    });
  });

  group('coordinate_plane', () {
    test('المسافة بين نقطتين', () {
      expect(CoordinateMath.distance(1, 2, 4, 6), 5);
      expect(CoordinateMath.distanceEquation(1, 2, 4, 6), '√(3² + 4²) = √25 = 5');
      expect(CoordinateMath.distanceEquation(0, 0, 1, 1), '√(1² + 1²) = √2 ≈ 1.41');
      expect(CoordinateMath.distanceSentence(0, 0, 5, 0), contains('أفقي'));
      expect(CoordinateMath.distanceSentence(2, 2, 2, 2), contains('صفر'));
    });

    test('الأرباع', () {
      expect(CoordinateMath.quadrant(1, 1), 1);
      expect(CoordinateMath.quadrant(-1, 1), 2);
      expect(CoordinateMath.quadrant(-1, -1), 3);
      expect(CoordinateMath.quadrant(1, -1), 4);
      expect(CoordinateMath.quadrant(0, 3), 0);
    });

    test('نظام المعادلتين: التقاطع هو الحل', () {
      for (final s in CoordinateMath.systems) {
        final pt = CoordinateMath.intersection(s.first, s.second)!;
        expect(s.first.holds(pt.$1.round(), pt.$2.round()), isTrue, reason: s.first.text);
        expect(s.second.holds(pt.$1.round(), pt.$2.round()), isTrue, reason: s.second.text);
      }
      final s0 = CoordinateMath.systems[0];
      expect(CoordinateMath.intersection(s0.first, s0.second), (15.0, 10.0));
      expect(CoordinateMath.systemSentence(s0, 15, 10), contains('هذا هو الحل'));
      expect(CoordinateMath.systemSentence(s0, 5, 20), contains('✗'));
      expect(CoordinateMath.systemBig(s0, 15, 10), 'q = 15 ، c = 10');
    });

    test('تحويل الإحداثيات للشاشة وبالعكس', () {
      const v = PlaneView(-5, 5, -5, 5);
      const size = Size(300, 200);
      final o = v.toScreen(2, -3, size);
      final (x, y) = v.toData(o, size);
      expect(x, closeTo(2, 1e-9));
      expect(y, closeTo(-3, 1e-9));
      expect(v.toScreen(0, 0, size), isA<Offset>());
    });
  });

  group('bar_chart', () {
    test('المتوسط', () {
      const v = [15, 20, 10, 25, 30];
      expect(StatsMath.mean(v), 20);
      expect(StatsMath.meanEquation(v), '(15 + 20 + 10 + 25 + 30) ÷ 5 = 20');
    });

    test('الوسيط والمنوال', () {
      const v = [7, 3, 9, 3, 5, 8];
      expect(StatsMath.median(v), 6);
      expect(StatsMath.median([1, 2, 3]), 2);
      expect(StatsMath.modes(v), [3]);
      expect(StatsMath.modes([1, 2, 3]), isEmpty);
      expect(StatsMath.modes([1, 1, 2, 2]), [1, 2]);
      expect(StatsMath.medianEquation(v), '3, 3, 5, 7, 8, 9');
    });

    test('المدى والرسم الدائري', () {
      const v = [28, 31, 35, 30, 41, 33, 29];
      expect(StatsMath.range(v), 13);
      expect(StatsMath.rangeEquation(v), '41 - 28 = 13');
      expect(StatsMath.pieEquation(400, 1000), '400 ÷ 1000 × 360° = 144°');
      expect(StatsMath.percent(400, 1000), 40);
      expect(StatsMath.angle(5, 0), 0);
      expect(StatsMode.forLesson('u5l5'), StatsMode.pie);
    });
  });

  group('probability_spinner', () {
    test('القطاع تحت السهم بعد الدوران', () {
      expect(SpinnerMath.sectorAt(0, 6), 0);
      for (final n in [2, 6]) {
        final s = 2 * math.pi / n;
        for (var sector = 0; sector < n; sector++) {
          expect(SpinnerMath.sectorAt(-(sector + 0.5) * s, n), sector);
        }
      }
    });

    test('زاوية التوقف تقع على القطاع المطلوب وتتقدّم للأمام', () {
      final rng = math.Random(7);
      var angle = 0.0;
      for (var i = 0; i < 40; i++) {
        final n = i.isEven ? 6 : 2;
        final sector = rng.nextInt(n);
        final next = SpinnerMath.targetAngle(angle, sector, n, offset: 0.2 + 0.6 * rng.nextDouble(), turns: 3);
        expect(next, greaterThan(angle + 2 * math.pi * 3 - 1e-9));
        expect(SpinnerMath.sectorAt(next, n), sector);
        angle = next;
      }
    });

    test('المتوقع بالعدّ الكامل', () {
      expect(SpinnerMath.expected([6], SpinnerMath.dieEvents[0]), (3, 6));
      expect(SpinnerMath.expected([6], SpinnerMath.dieEvents[2]), (2, 6));
      expect(SpinnerMath.expected([2, 2], SpinnerMath.compoundEvents[0]), (1, 4));
      expect(SpinnerMath.expected([2, 2], SpinnerMath.compoundEvents[1]), (3, 4));
      expect(SpinnerMath.expected([2, 2], SpinnerMath.compoundEvents[2]), (1, 4));
      expect(SpinnerMath.expectedText(3, 6), '3/6 = 1/2 = 50%');
      expect(SpinnerMath.expectedText(1, 4), '1/4 = 25%');
      expect(SpinnerMath.resultText(7, 12), '7/12 ≈ 58%');
      expect(SpinnerMath.resultText(0, 0), '');
    });
  });

  group('function_graph', () {
    test('الأوضاع حسب الدرس', () {
      expect(FunctionMode.forLesson('u6l1'), FunctionMode.machine);
      expect(FunctionMode.forLesson('u6l2'), FunctionMode.table);
      expect(FunctionMode.forLesson('u6l3'), FunctionMode.slope);
      expect(FunctionMode.forLesson('u6l4'), FunctionMode.linear);
      expect(FunctionMode.forLesson('u6l5'), FunctionMode.story);
      expect(FunctionMode.forLesson('u6l6'), FunctionMode.quadratic);
      expect(FunctionMode.forLesson('u6l7'), FunctionMode.exponential);
    });

    test('نصوص المعادلات', () {
      expect(FunctionMath.linearText(2, 1), 'y = 2x + 1');
      expect(FunctionMath.linearText(1, 0), 'y = x');
      expect(FunctionMath.linearText(-1, -3), 'y = -x - 3');
      expect(FunctionMath.linearText(0, 4), 'y = 4');
      expect(FunctionMath.linearText(2.5, 0), 'y = 2.5x');
      expect(FunctionMath.quadraticText(-5, 20, 0), 'y = -5x² + 20x');
      expect(FunctionMath.quadraticText(1, 0, -4), 'y = x² - 4');
      expect(FunctionMath.quadraticText(2, -3, 1), 'y = 2x² - 3x + 1');
      expect(FunctionMath.quadraticText(0, 0, 0), 'y = 0');
    });

    test('الدالة الخطية والآلة', () {
      expect(FunctionMath.machineEquation(8), 'f(8) = 3 × 8 + 15 = 39');
      expect(FunctionMath.xIntercept(2, -4), 2);
      expect(FunctionMath.xIntercept(0, 3), isNull);
      expect(FunctionMath.tableSentence(2, -1), 'x = 0 → y = -1   ،   x = 1 → y = 1   ،   x = 2 → y = 3');
      expect(FunctionMath.linearSentence(2, 1), contains('يصعد'));
    });

    test('الميل', () {
      expect(FunctionMath.slopeEquation(1, 2, 4, 8), 'm = (8 - 2) ÷ (4 - 1) = 2');
      expect(FunctionMath.slopeEquation(3, 1, 3, 5), contains('غير معرّف'));
      expect(FunctionMath.slopeSentence(1, 2, 4, 8), contains('يصعد'));
      expect(FunctionMath.slopeSentence(1, 8, 4, 2), contains('ينزل'));
      expect(FunctionMath.slopeSentence(1, 2, 4, 2), contains('أفقي'));
    });

    test('قصة الرسم والتربيعي والأسّي', () {
      expect(FunctionMath.story(5), 250);
      expect(FunctionMath.story(20), 500);
      expect(FunctionMath.story(35), 250);
      expect(FunctionMath.story(40), 0);
      expect(FunctionMath.storyPhase(20), contains('أفقي'));
      expect(FunctionMath.vertex(-5, 20, 0), (2.0, 20.0));
      expect(FunctionMath.vertex(0, 1, 1), isNull);
      expect(FunctionMath.quadratic(-5, 20, 0, 2), 20);
      expect(FunctionMath.exponentialEquation(1000, 10, 3), '1000 × 1.1³ = 1331');
      expect(FunctionMath.simple(1000, 10, 3), 1300);
      expect(FunctionMath.sup(10), '¹⁰');
    });
  });
}
