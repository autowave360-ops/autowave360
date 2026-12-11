import 'package:flutter/material.dart';

/// AutoWave palette: black and white.
///
/// - [ink] (black) carries text, primary buttons and the dark hero areas.
/// - [canvas] is the page; white [surface] holds grouped content.
/// - [signal] is white. It is the accent on dark areas (logo, buttons on ink).
/// - [alert] red is the only colour left, kept for danger and destructive
///   actions so errors stay unmistakable.
///
/// [go], [star] and [location] used to be green, amber and blue. They are
/// aliases of [ink] now, so every screen is monochrome without being edited.
abstract final class AppColors {
  // Neutrals
  static const ink = Color(0xFF0A0A0A);
  static const inkRaised = Color(0xFF1C1C1C); // panels inside a dark area
  static const inkLine = Color(0xFF333333); // borders inside a dark area
  static const onInkMuted = Color(0xFFA6A6A6); // secondary text on ink
  static const body = Color(0xFF3D434B);
  static const muted = Color(0xFF787E88);
  static const canvas = Color(0xFFF1F2F4);
  static const surface = Colors.white;
  static const line = Color(0xFFE5E7EA);
  static const disabled = Color(0xFFC3C8CE);

  // Brand
  static const signal = Colors.white;
  static const signalSoft = Color(0xFFE9EBEE);

  // Meaning
  static const go = ink;
  static const goSoft = Color(0xFFE9EBEE);
  static const alert = Color(0xFFC8372D);
  static const alertSoft = Color(0xFFFBEAE8);
  static const star = ink;

  /// The "you are here" dot.
  static const location = ink;
}
