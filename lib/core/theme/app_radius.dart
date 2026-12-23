import 'package:material_ui/material_ui.dart';

/// Thang bo góc chuẩn theo `MASTER.md`.
abstract final class AppRadius {
  static const double small = 8.0;
  static const double medium = 12.0;
  static const double large = 16.0;
  static const double full = 999.0;

  static const BorderRadius borderSmall = BorderRadius.all(Radius.circular(small));
  static const BorderRadius borderMedium = BorderRadius.all(Radius.circular(medium));
  static const BorderRadius borderLarge = BorderRadius.all(Radius.circular(large));
  static const BorderRadius borderFull = BorderRadius.all(Radius.circular(full));
}
