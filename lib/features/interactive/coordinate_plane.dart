// رسم «المستوى الإحداثي» التفاعلي (coordinate_plane). الدروس:
// u4l7 (المسافة بين نقطتين: اسحب A و B) و u3l9 (نظام معادلتين: اسحب نقطة وشوف تحقق المعادلتين).
// الحساب دوال نقية في [CoordinateMath].
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import 'interactive_common.dart';
import 'plane_canvas.dart';

/// معادلة خطية a·x + b·y = c.
@immutable
class LinearEq {
  const LinearEq(this.a, this.b, this.c, this.text);

  final int a, b, c;
  final String text;

  double yAt(double x) => b == 0 ? double.nan : (c - a * x) / b;
  int valueAt(int x, int y) => a * x + b * y;
  bool holds(int x, int y) => valueAt(x, y) == c;
}

@immutable
class LinearSystem {
  const LinearSystem(this.first, this.second, this.xName, this.yName, this.view);

  final LinearEq first, second;
  final String xName, yName;
  final PlaneView view;
}

abstract final class CoordinateMath {
  static double distance(int x1, int y1, int x2, int y2) =>
      math.sqrt(((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1)).toDouble());

  static String distanceEquation(int x1, int y1, int x2, int y2) {
    final dx = (x2 - x1).abs(), dy = (y2 - y1).abs();
    final sum = dx * dx + dy * dy;
    final root = math.sqrt(sum);
    final exact = root.round() * root.round() == sum;
    return '√($dx² + $dy²) = √$sum ${exact ? '=' : '≈'} ${exact ? root.round() : fmtNum(root)}';
  }

  static String distanceSentence(int x1, int y1, int x2, int y2) {
    final dx = (x2 - x1).abs(), dy = (y2 - y1).abs();
    if (dx == 0 && dy == 0) return 'النقطتان على بعض: المسافة صفر.';
    if (dx == 0 || dy == 0) return 'النقطتان على خط ${dx == 0 ? 'عمودي' : 'أفقي'}: المسافة نعدّها مباشرة، ${math.max(dx, dy)} خانات.';
    return 'الفرق الأفقي $dx والعمودي $dy، والمسافة هي وتر المثلث القائم (فيثاغورس).';
  }

  /// الربع (1..4) أو 0 لو على محور.
  static int quadrant(num x, num y) {
    if (x == 0 || y == 0) return 0;
    if (x > 0) return y > 0 ? 1 : 4;
    return y > 0 ? 2 : 3;
  }

  static String quadrantName(num x, num y) {
    final q = quadrant(x, y);
    return q == 0 ? 'على المحور' : 'الربع ${const ['', 'الأول', 'الثاني', 'الثالث', 'الرابع'][q]}';
  }

  /// نقطة التقاطع (أو null لو متوازيين).
  static (double, double)? intersection(LinearEq p, LinearEq q) {
    final det = p.a * q.b - q.a * p.b;
    if (det == 0) return null;
    return ((p.c * q.b - q.c * p.b) / det, (p.a * q.c - q.a * p.c) / det);
  }

  static const systems = <LinearSystem>[
    LinearSystem(LinearEq(2, 1, 40, '2q + c = 40'), LinearEq(1, 1, 25, 'q + c = 25'), 'q', 'c', PlaneView(0, 30, 0, 50, xTick: 5, yTick: 10, xLabelEvery: 1, yLabelEvery: 1)),
    LinearSystem(LinearEq(1, 1, 10, 'x + y = 10'), LinearEq(1, -1, 2, 'x - y = 2'), 'x', 'y', PlaneView(-2, 12, -4, 12, xTick: 2, yTick: 2)),
    LinearSystem(LinearEq(2, 1, 10, '2x + y = 10'), LinearEq(1, -1, 2, 'x - y = 2'), 'x', 'y', PlaneView(-2, 12, -6, 12, xTick: 2, yTick: 2)),
  ];

  static String systemBig(LinearSystem s, int x, int y) => '${s.xName} = $x ، ${s.yName} = $y';

  static String systemSentence(LinearSystem s, int x, int y) {
    String line(LinearEq e, String name) {
      final v = e.valueAt(x, y);
      return '$name: $v ${v == e.c ? '= ${e.c} ✓' : '≠ ${e.c} ✗'}';
    }

    final both = s.first.holds(x, y) && s.second.holds(x, y);
    final tail = both ? 'النقطة تحقق المعادلتين: هذا هو الحل!' : 'اسحب النقطة لين تحقق المعادلتين.';
    return '${line(s.first, 'الأولى')}  ${line(s.second, 'الثانية')}. $tail';
  }
}

class CoordinatePlaneInteractive extends StatefulWidget {
  const CoordinatePlaneInteractive({super.key, required this.lessonId, this.textScale = 1});

  final String lessonId;
  final double textScale;

  @override
  State<CoordinatePlaneInteractive> createState() => _CoordinatePlaneState();
}

class _CoordinatePlaneState extends State<CoordinatePlaneInteractive> {
  late final bool systemMode = widget.lessonId == 'u3l9';

  // وضع المسافة.
  (int, int) _a = (1, 2), _b = (4, 6);

  // وضع النظام.
  int _preset = 0;
  (int, int) _p = (5, 20);

  @override
  Widget build(BuildContext context) {
    final ic = context.colors.interactive;
    if (!systemMode) {
      const view = PlaneView(-8, 8, -8, 8, xTick: 1, yTick: 1, xLabelEvery: 2, yLabelEvery: 2);
      return InteractiveShell(
        instruction: 'اسحب النقطتين وشوف المسافة بينهما.',
        canvas: PlaneCanvas(
          view: view,
          height: 270,
          semanticLabel: 'مستوى إحداثي: A(${_a.$1}, ${_a.$2}) و B(${_b.$1}, ${_b.$2})',
          segments: [
            PlaneSegment(_a.$1.toDouble(), _a.$2.toDouble(), _b.$1.toDouble(), _a.$2.toDouble(), ic.secondaryStroke),
            PlaneSegment(_b.$1.toDouble(), _a.$2.toDouble(), _b.$1.toDouble(), _b.$2.toDouble(), ic.secondaryStroke),
            PlaneSegment(_a.$1.toDouble(), _a.$2.toDouble(), _b.$1.toDouble(), _b.$2.toDouble(), ic.highlight, dashed: false),
          ],
          points: [
            PlanePoint(x: _a.$1.toDouble(), y: _a.$2.toDouble(), color: ic.handle, label: 'A(${_a.$1}, ${_a.$2})'),
            PlanePoint(x: _b.$1.toDouble(), y: _b.$2.toDouble(), color: ic.secondaryStroke, label: 'B(${_b.$1}, ${_b.$2})'),
          ],
          onPointChanged: (i, x, y) => setState(() => i == 0 ? _a = (x.round(), y.round()) : _b = (x.round(), y.round())),
        ),
        big: CoordinateMath.distanceEquation(_a.$1, _a.$2, _b.$1, _b.$2),
        sentence: CoordinateMath.distanceSentence(_a.$1, _a.$2, _b.$1, _b.$2),
        textScale: widget.textScale,
      );
    }
    final s = CoordinateMath.systems[_preset];
    return InteractiveShell(
      instruction: 'اسحب النقطة لين تطلع على الخطين مع بعض.',
      canvas: PlaneCanvas(
        view: s.view,
        height: 270,
        semanticLabel: 'خطان: ${s.first.text} و ${s.second.text}، النقطة (${_p.$1}, ${_p.$2})',
        curves: [PlaneCurve(s.first.yAt, ic.handle), PlaneCurve(s.second.yAt, ic.highlight)],
        points: [
          PlanePoint(
            x: _p.$1.toDouble(),
            y: _p.$2.toDouble(),
            color: s.first.holds(_p.$1, _p.$2) && s.second.holds(_p.$1, _p.$2) ? ic.highlight : ic.secondaryStroke,
            label: '(${_p.$1}, ${_p.$2})',
          ),
        ],
        onPointChanged: (i, x, y) => setState(() => _p = (x.round(), y.round())),
      ),
      controls: [
        Row(children: [
          Expanded(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text('${s.first.text}   |   ${s.second.text}',
                  key: const ValueKey('ix-equation'), style: context.type.title.copyWith(color: Theme.of(context).colorScheme.onSurface)),
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => setState(() {
              _preset = (_preset + 1) % CoordinateMath.systems.length;
              final next = CoordinateMath.systems[_preset].view;
              _p = (((next.xmin + next.xmax) / 4).round(), ((next.ymin + next.ymax) / 4).round());
            }),
            icon: const Icon(Icons.refresh),
            label: const Text('مثال ثاني'),
          ),
        ]),
      ],
      big: CoordinateMath.systemBig(s, _p.$1, _p.$2),
      sentence: CoordinateMath.systemSentence(s, _p.$1, _p.$2),
      textScale: widget.textScale,
    );
  }
}
