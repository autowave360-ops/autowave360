import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Shown when there's nothing to list or something failed to load. The text
/// should say what to do next, not just that something is missing.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.action});

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 36, color: AppColors.muted),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: AppText.h3),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: AppText.body.copyWith(color: AppColors.muted)),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

/// Centered spinner with breathing room, for lists that are loading.
class LoadingBlock extends StatelessWidget {
  const LoadingBlock({super.key, this.height = 160});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(height: height, child: const Center(child: CircularProgressIndicator()));
}
