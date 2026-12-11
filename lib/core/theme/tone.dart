import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The few meanings a coloured element can carry. Pick one of these instead of
/// mixing colours by hand, so the same state always looks the same.
enum Tone {
  /// Plain information.
  neutral(AppColors.ink, AppColors.canvas),

  /// Needs the user's attention or action (waiting, pay now).
  brand(AppColors.ink, AppColors.signalSoft),

  /// Money secured or earned, a job done.
  success(AppColors.go, AppColors.goSoft),

  /// Something went wrong or is unsafe.
  danger(AppColors.alert, AppColors.alertSoft),

  /// Finished or no longer relevant.
  quiet(AppColors.muted, AppColors.canvas);

  const Tone(this.foreground, this.background);

  final Color foreground;
  final Color background;
}
