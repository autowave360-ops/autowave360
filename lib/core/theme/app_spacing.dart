import 'package:flutter/widgets.dart';

/// Spacing scale. Everything on screen sits on these steps.
abstract final class AppSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;

  /// Side margin for page content.
  static const page = 20.0;
  static const pagePadding = EdgeInsets.fromLTRB(page, 8, page, 32);
}

/// Corner radii. Controls are tighter than the surfaces that hold them.
abstract final class AppRadius {
  static const control = 18.0;
  static const surface = 26.0;
  static const sheet = 32.0;
  static const pill = 100.0;
}
