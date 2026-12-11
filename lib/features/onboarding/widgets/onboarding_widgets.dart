import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// A step's scrolling page: big title, short explanation, then the content.
class StepPage extends StatelessWidget {
  const StepPage({super.key, required this.title, this.subtitle, required this.children});

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.lg, AppSpace.xl, AppSpace.xl),
      children: [
        Text(title, style: AppText.h1),
        if (subtitle != null) ...[
          const SizedBox(height: AppSpace.sm),
          Text(subtitle!, style: AppText.body.copyWith(color: AppColors.muted)),
        ],
        const SizedBox(height: AppSpace.xl),
        ...children,
      ],
    );
  }
}

/// Small bold label above a group of choices.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.xl, bottom: AppSpace.md),
      child: Text(text, style: AppText.title.copyWith(fontWeight: FontWeight.w800)),
    );
  }
}

/// Pick one.
class SingleChoice extends StatelessWidget {
  const SingleChoice({super.key, required this.options, required this.value, required this.onChanged});

  final List<String> options;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      children: [
        for (final o in options)
          ChoiceChip(label: Text(o), selected: value == o, onSelected: (on) => onChanged(on ? o : null)),
      ],
    );
  }
}

/// Pick any number.
class MultiChoice extends StatelessWidget {
  const MultiChoice({super.key, required this.options, required this.selected, required this.onToggle});

  final List<String> options;
  final Set<String> selected;
  final void Function(String option, bool on) onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      children: [
        for (final o in options)
          FilterChip(label: Text(o), selected: selected.contains(o), onSelected: (on) => onToggle(o, on)),
      ],
    );
  }
}

/// A detail we already have (verified email or phone). Shown, not editable.
class LockedField extends StatelessWidget {
  const LockedField({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.verified_rounded, color: AppColors.ink, size: 22),
      ),
      child: Text(value, style: AppText.title.copyWith(fontSize: 16)),
    );
  }
}
