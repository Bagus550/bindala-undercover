import 'package:material_ui/material_ui.dart';

abstract final class AppRadii {
  static const double sm = 4;
  static const double md = 12;
  static const double lg = 16;
  static const double base = 8;
  static const double full = 9999;

  static const BorderRadius smRadius = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius baseRadius = BorderRadius.all(
    Radius.circular(base),
  );
  static const BorderRadius mdRadius = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgRadius = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius fullRadius = BorderRadius.all(
    Radius.circular(full),
  );
}
