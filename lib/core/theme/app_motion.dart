import 'package:material_ui/material_ui.dart';

abstract final class AppMotion {
  static const Duration stateChangeDuration = Duration(milliseconds: 100);
  static const Duration surfaceEnterDuration = Duration(milliseconds: 220);
  static const Duration surfaceExitDuration = Duration(milliseconds: 150);

  static const Curve stateChangeCurve = Curves.easeOut;
  static const Curve surfaceEnterCurve = Cubic(0.2, 0, 0, 1);
  static const Curve surfaceExitCurve = Cubic(0.3, 0, 1, 1);
}
