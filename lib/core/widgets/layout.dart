import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// "Label ............ value" on one line.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow(this.label, this.value, {super.key, this.strong = false, this.valueColor = AppColors.ink});

  final String label;
  final String value;
  final bool strong;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppText.body.copyWith(color: AppColors.muted))),
          Text(
            value,
            style: AppText.body.copyWith(color: valueColor, fontWeight: strong ? FontWeight.w800 : FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// White bar pinned to the bottom of a screen for its main action. Pass it as
/// a Scaffold's `bottomNavigationBar` so the content scrolls above it.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.page, AppSpace.md, AppSpace.page, AppSpace.md),
          child: child,
        ),
      ),
    );
  }
}

/// Standard content for a modal bottom sheet: title, optional subtitle, then
/// [children]. Handles side margins, the keyboard and scrolling.
class SheetBody extends StatelessWidget {
  const SheetBody({super.key, required this.title, this.subtitle, required this.children});

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpace.page, 0, AppSpace.page, AppSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: AppText.h2),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, style: AppText.body.copyWith(color: AppColors.muted)),
            ],
            const SizedBox(height: AppSpace.lg + 2),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Opens [child] as a modal bottom sheet that can grow with the keyboard.
Future<T?> showAppSheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(context: context, isScrollControlled: true, builder: (_) => SafeArea(top: false, child: child));
}

/// A tappable field-like row that opens a picker (address, date).
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final empty = value == null || value!.isEmpty;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        side: const BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.lg, 12, AppSpace.md, 12),
          child: Row(
            children: [
              Icon(icon, color: AppColors.ink, size: 22),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.small.copyWith(fontSize: 12)),
                    const SizedBox(height: 1),
                    Text(
                      empty ? placeholder : value!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title.copyWith(color: empty ? AppColors.muted : AppColors.ink),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
