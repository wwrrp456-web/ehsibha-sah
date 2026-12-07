// يربط نوع الرسم التفاعلي (حقل `interactive` في الدرس) بالودجت المناسب.
import 'package:material_ui/material_ui.dart';

import '../../content/models/lesson.dart';
import 'angle.dart';
import 'balance_scale.dart';
import 'bar_chart.dart';
import 'coordinate_plane.dart';
import 'fraction_bar.dart';
import 'function_graph.dart';
import 'number_line.dart';
import 'probability_spinner.dart';
import 'right_triangle.dart';
import 'shape_area.dart';

/// بطاقة «جرّب بنفسك» للدرس [lessonId] من نوع [type].
Widget buildInteractive(InteractiveType type, {required String lessonId, double textScale = 1}) => switch (type) {
      InteractiveType.numberLine => NumberLineInteractive(lessonId: lessonId, textScale: textScale),
      InteractiveType.fractionBar => FractionBarInteractive(lessonId: lessonId, textScale: textScale),
      InteractiveType.balanceScale => BalanceScaleInteractive(lessonId: lessonId, textScale: textScale),
      InteractiveType.shapeArea => ShapeAreaInteractive(lessonId: lessonId, textScale: textScale),
      InteractiveType.angle => AngleInteractive(lessonId: lessonId, textScale: textScale),
      InteractiveType.rightTriangle => RightTriangleInteractive(lessonId: lessonId, textScale: textScale),
      InteractiveType.coordinatePlane => CoordinatePlaneInteractive(lessonId: lessonId, textScale: textScale),
      InteractiveType.barChart => BarChartInteractive(lessonId: lessonId, textScale: textScale),
      InteractiveType.probabilitySpinner => ProbabilitySpinnerInteractive(lessonId: lessonId, textScale: textScale),
      InteractiveType.functionGraph => FunctionGraphInteractive(lessonId: lessonId, textScale: textScale),
    };
