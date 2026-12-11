import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Rounded square with someone's initials. Mechanics use the yellow tint,
/// drivers the neutral one, so you can tell who's who at a glance.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = 48,
    this.background = AppColors.signalSoft,
    this.foreground = AppColors.ink,
  });

  final String name;
  final double size;
  final Color background;
  final Color foreground;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(size * 0.3)),
      child: Text(
        _initials,
        style: TextStyle(fontFamily: AppText.display, fontWeight: FontWeight.w800, fontSize: size * 0.34, color: foreground),
      ),
    );
  }
}
