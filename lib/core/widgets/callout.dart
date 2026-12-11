import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/tone.dart';

/// A tinted block that explains a state: money held, waiting to pay, a
/// safety warning. Optional [child] goes underneath (usually a button).
class Callout extends StatelessWidget {
  const Callout({
    super.key,
    required this.message,
    this.title,
    this.icon,
    this.tone = Tone.neutral,
    this.trailing,
    this.child,
  });

  final String? title;
  final String message;
  final IconData? icon;
  final Tone tone;

  /// Shown on the title line, right-aligned (a price, for example).
  final Widget? trailing;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final fg = tone.foreground;
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(color: tone.background, borderRadius: BorderRadius.circular(AppRadius.surface - 4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 20, color: fg)),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null) ...[
                      Text(title!, style: AppText.title.copyWith(color: fg, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                    ],
                    Text(message, style: AppText.small.copyWith(color: title == null ? fg : AppText.body.color)),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: AppSpace.md), trailing!],
            ],
          ),
          if (child != null) ...[const SizedBox(height: AppSpace.md), child!],
        ],
      ),
    );
  }
}

/// Small rounded label for a status ("Paid", "Above budget").
class StatusPill extends StatelessWidget {
  const StatusPill(this.text, {super.key, this.tone = Tone.neutral, this.icon});

  final String text;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: tone.background, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: tone.foreground), const SizedBox(width: 4)],
          Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: tone.foreground)),
        ],
      ),
    );
  }
}
