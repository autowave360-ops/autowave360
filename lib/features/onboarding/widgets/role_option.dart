import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';

/// One of the two "how will you use AutoWave" choices.
class RoleOption extends StatelessWidget {
  const RoleOption({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: AppSurface(
        onTap: onTap,
        selected: selected,
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            IconBadge(
              icon,
              size: 48,
              color: selected ? Colors.white : AppColors.ink,
              background: selected ? AppColors.ink : AppColors.canvas,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.h3),
                  const SizedBox(height: 3),
                  Text(description, style: AppText.small),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: selected ? AppColors.ink : AppColors.line,
            ),
          ],
        ),
      ),
    );
  }
}
