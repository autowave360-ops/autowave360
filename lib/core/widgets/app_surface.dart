import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// A white block on the concrete page. No border and no shadow: the contrast
/// with the page is enough. Tappable when [onTap] is set.
class AppSurface extends StatelessWidget {
  const AppSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.lg),
    this.color = AppColors.surface,
    this.onTap,
    this.selected = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final VoidCallback? onTap;

  /// Draws an asphalt outline, for single-choice options.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.surface);
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: selected ? const BorderSide(color: AppColors.ink, width: 2) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Rows stacked in one white surface with hairlines between them, like a
/// settings list. The cleanest way to show several related items.
class GroupedList extends StatelessWidget {
  const GroupedList({super.key, required this.children, this.dividerIndent = AppSpace.lg});

  final List<Widget> children;

  /// Where the hairline starts. Match it to the text column of the rows.
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(indent: dividerIndent),
            children[i],
          ],
        ],
      ),
    );
  }
}
