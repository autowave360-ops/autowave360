import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// Icon in a soft round badge. Used at the start of list rows.
class IconBadge extends StatelessWidget {
  const IconBadge(
    this.icon, {
    super.key,
    this.color = AppColors.ink,
    this.background = AppColors.canvas,
    this.size = 44,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

/// The one row layout used across the app: leading, title and subtitle,
/// trailing. Shows a chevron when tappable unless [trailing] is given.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.titleColor = AppColors.ink,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: 14),
    this.subtitleMaxLines = 2,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color titleColor;
  final EdgeInsetsGeometry padding;
  final int subtitleMaxLines;

  @override
  Widget build(BuildContext context) {
    final end = trailing ?? (onTap == null ? null : const Icon(Icons.chevron_right_rounded, color: AppColors.muted));
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 14)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.title.copyWith(color: titleColor)),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, maxLines: subtitleMaxLines, overflow: TextOverflow.ellipsis, style: AppText.small),
                  ],
                ],
              ),
            ),
            if (end != null) ...[const SizedBox(width: AppSpace.md), end],
          ],
        ),
      ),
    );
  }
}
