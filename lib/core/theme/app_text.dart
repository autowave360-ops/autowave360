import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Archivo for everything: medium-weight titles, regular body text. Archivo
/// Expanded (wide) is kept only for the AutoWave wordmark and a few figures.
abstract final class AppText {
  static const family = 'Archivo';
  static const display = 'ArchivoExpanded';

  /// Hero numbers: ETA, wallet balance, countdown.
  static const figure = TextStyle(
    fontFamily: family,
    fontSize: 38,
    height: 1.0,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    letterSpacing: -1.2,
  );

  /// Big page titles. Medium weight and tight, like a modern banking app,
  /// not heavy.
  static const h1 = TextStyle(
    fontFamily: family,
    fontSize: 30,
    height: 1.13,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    letterSpacing: -0.9,
  );

  static const h2 = TextStyle(
    fontFamily: family,
    fontSize: 22,
    height: 1.2,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    letterSpacing: -0.5,
  );

  static const h3 = TextStyle(
    fontFamily: family,
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );

  static const title = TextStyle(
    fontFamily: family,
    fontSize: 15.5,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );

  static const body = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: AppColors.body,
  );

  static const small = TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: AppColors.muted,
  );

  /// Prices inside rows and cards.
  static const price = TextStyle(
    fontFamily: display,
    fontSize: 16,
    height: 1.2,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );
}
