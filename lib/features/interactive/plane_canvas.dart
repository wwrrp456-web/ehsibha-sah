// مستوى إحداثي عام (شبكة ومحورين ومنحنيات ونقاط قابلة للسحب)، تستعمله
// رسوم coordinate_plane و function_graph. الألوان من color.interactive.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import 'interactive_common.dart';

@immutable
class PlanePoint {
  const PlanePoint({required this.x, required this.y, required this.color, this.label = '', this.draggable = true});

  final double x, y;
  final Color color;
  final String label;
  final bool draggable;
}

@immutable
class PlaneCurve {
  const PlaneCurve(this.f, this.color, {this.width = 3.5, this.dashed = false});

  final double Function(double x) f;
  final Color color;
  final double width;
  final bool dashed;
}

@immutable
class PlaneSegment {
  const PlaneSegment(this.x1, this.y1, this.x2, this.y2, this.color, {this.dashed = true});

  final double x1, y1, x2, y2;
  final Color color;
  final bool dashed;
}

/// نافذة العرض ومقاييسها (دوال نقية للتحويل بين الإحداثيات والشاشة).
@immutable
class PlaneView {
  const PlaneView(this.xmin, this.xmax, this.ymin, this.ymax, {this.xTick = 1, this.yTick = 1, this.xLabelEvery = 1, this.yLabelEvery = 1});

  final double xmin, xmax, ymin, ymax;
  final double xTick, yTick;
  final int xLabelEvery, yLabelEvery;

  static const padLeft = 30.0, padRight = 16.0, padTop = 14.0, padBottom = 24.0;

  Rect plot(Size s) => Rect.fromLTRB(padLeft, padTop, s.width - padRight, s.height - padBottom);

  Offset toScreen(double x, double y, Size s) {
    final r = plot(s);
    return Offset(r.left + (x - xmin) / (xmax - xmin) * r.width, r.bottom - (y - ymin) / (ymax - ymin) * r.height);
  }

  (double, double) toData(Offset o, Size s) {
    final r = plot(s);
    return (xmin + (o.dx - r.left) / r.width * (xmax - xmin), ymin + (r.bottom - o.dy) / r.height * (ymax - ymin));
  }
}

class PlaneCanvas extends StatefulWidget {
  const PlaneCanvas({
    super.key,
    required this.view,
    this.curves = const [],
    this.points = const [],
    this.segments = const [],
    this.onPointChanged,
    this.snapX = 1,
    this.snapY = 1,
    this.height = 250,
    this.semanticLabel = 'مستوى إحداثي',
  });

  final PlaneView view;
  final List<PlaneCurve> curves;
  final List<PlanePoint> points;
  final List<PlaneSegment> segments;
  final void Function(int index, double x, double y)? onPointChanged;
  final double snapX, snapY;
  final double height;
  final String semanticLabel;

  @override
  State<PlaneCanvas> createState() => _PlaneCanvasState();
}

class _PlaneCanvasState extends State<PlaneCanvas> {
  int? _dragging;

  PlaneView get view => widget.view;
  List<PlanePoint> get points => widget.points;

  double _snap(double v, double step) => double.parse(((v / step).round() * step).toStringAsFixed(4));

  void _update(int? i, Offset local, Size size) {
    if (i == null || widget.onPointChanged == null) return;
    var (x, y) = view.toData(local, size);
    x = _snap(x.clamp(view.xmin, view.xmax), widget.snapX);
    y = _snap(y.clamp(view.ymin, view.ymax), widget.snapY);
    final pt = points[i];
    if (x != pt.x || y != pt.y) widget.onPointChanged!(i, x, y);
  }

  int? _nearest(Offset local, Size size) {
    int? best;
    var bestD = double.infinity;
    for (var i = 0; i < points.length; i++) {
      if (!points[i].draggable) continue;
      final d = (view.toScreen(points[i].x, points[i].y, size) - local).distance;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.colors.interactive;
    final canDrag = points.any((p) => p.draggable) && widget.onPointChanged != null;
    return Semantics(
      label: widget.semanticLabel,
      child: InteractiveFrame(
        height: widget.height,
        child: LayoutBuilder(builder: (context, c) {
          final size = Size(c.maxWidth, widget.height);
          final paint = CustomPaint(
            size: size,
            painter: _PlanePainter(
              view: view,
              curves: widget.curves,
              points: points,
              segments: widget.segments,
              palette: palette,
              textStyle: context.type.label,
              surface: Theme.of(context).colorScheme.surface,
            ),
          );
          if (!canDrag) return paint;
          return DragSurface(
            onDown: (o) {
              _dragging = _nearest(o, size);
              _update(_dragging, o, size);
            },
            onMove: (o) => _update(_dragging, o, size),
            onUp: () => _dragging = null,
            child: paint,
          );
        }),
      ),
    );
  }
}

class _PlanePainter extends CustomPainter {
  _PlanePainter({
    required this.view,
    required this.curves,
    required this.points,
    required this.segments,
    required this.palette,
    required this.textStyle,
    required this.surface,
  });

  final PlaneView view;
  final List<PlaneCurve> curves;
  final List<PlanePoint> points;
  final List<PlaneSegment> segments;
  final TokenInteractivePalette palette;
  final TextStyle textStyle;
  final Color surface;

  void _dashed(Canvas canvas, Offset a, Offset b, Paint paint, {bool dashed = true}) {
    if (!dashed) {
      canvas.drawLine(a, b, paint);
      return;
    }
    final len = (b - a).distance;
    if (len == 0) return;
    final dir = (b - a) / len;
    for (var d = 0.0; d < len; d += 12) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + 6, len), paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plot = view.plot(size);
    final grid = Paint()
      ..color = palette.grid
      ..strokeWidth = 1.2;
    final axis = Paint()
      ..color = palette.axis
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    final label = canvasLabelStyle(textStyle, palette, size: 11);

    // الشبكة والأرقام.
    var i = 0;
    for (var x = (view.xmin / view.xTick).ceil() * view.xTick; x <= view.xmax + 1e-9; x += view.xTick, i++) {
      final sx = view.toScreen(x, view.ymin, size).dx;
      canvas.drawLine(Offset(sx, plot.top), Offset(sx, plot.bottom), grid);
      if (((x / view.xTick).round()) % view.xLabelEvery == 0) {
        paintCenteredText(canvas, fmtNum(x), Offset(sx, plot.bottom + 12), label);
      }
    }
    for (var y = (view.ymin / view.yTick).ceil() * view.yTick; y <= view.ymax + 1e-9; y += view.yTick) {
      final sy = view.toScreen(view.xmin, y, size).dy;
      canvas.drawLine(Offset(plot.left, sy), Offset(plot.right, sy), grid);
      if (((y / view.yTick).round()) % view.yLabelEvery == 0) {
        paintCenteredText(canvas, fmtNum(y), Offset(plot.left - 14, sy), label);
      }
    }
    // المحوران.
    final x0 = view.xmin <= 0 && view.xmax >= 0 ? view.toScreen(0, 0, size).dx : plot.left;
    final y0 = view.ymin <= 0 && view.ymax >= 0 ? view.toScreen(0, 0, size).dy : plot.bottom;
    canvas.drawLine(Offset(plot.left, y0), Offset(plot.right, y0), axis);
    canvas.drawLine(Offset(x0, plot.top), Offset(x0, plot.bottom), axis);

    canvas.save();
    canvas.clipRect(plot.inflate(2));
    // المقاطع.
    for (final s in segments) {
      _dashed(
          canvas,
          view.toScreen(s.x1, s.y1, size),
          view.toScreen(s.x2, s.y2, size),
          Paint()
            ..color = s.color
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round,
          dashed: s.dashed);
    }
    // المنحنيات.
    for (final c in curves) {
      final path = Path();
      var pen = false;
      const n = 200;
      for (var k = 0; k <= n; k++) {
        final x = view.xmin + (view.xmax - view.xmin) * k / n;
        final y = c.f(x);
        if (!y.isFinite) {
          pen = false;
          continue;
        }
        final o = view.toScreen(x, y.clamp(view.ymin - (view.ymax - view.ymin) * 3, view.ymax + (view.ymax - view.ymin) * 3), size);
        if (pen) {
          path.lineTo(o.dx, o.dy);
        } else {
          path.moveTo(o.dx, o.dy);
          pen = true;
        }
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = c.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = c.width
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round);
    }
    canvas.restore();

    // النقاط.
    for (final p in points) {
      final o = view.toScreen(p.x, p.y, size);
      if (p.draggable) canvas.drawCircle(o, 17, Paint()..color = palette.handleRing);
      canvas.drawCircle(o, 9, Paint()..color = p.color);
      canvas.drawCircle(o, 3.5, Paint()..color = surface);
      if (p.label.isNotEmpty) {
        final tp = TextPainter(
            text: TextSpan(text: p.label, style: canvasLabelStyle(textStyle, palette, size: 12, color: surface)), textDirection: TextDirection.ltr)
          ..layout();
        final bw = tp.width + 12, bh = tp.height + 4;
        final cx = o.dx.clamp(bw / 2 + 2, size.width - bw / 2 - 2);
        final cy = o.dy - 26 < bh ? o.dy + 26 : o.dy - 26;
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: bw, height: bh), const Radius.circular(8)), Paint()..color = p.color);
        tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(_PlanePainter old) => true;
}
