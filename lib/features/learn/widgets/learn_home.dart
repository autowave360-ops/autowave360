import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/learn_options.dart';

/// What the learner sees before the first question: one big prompt box, the
/// two tools (scan a car, take a quiz), and a few things to ask.
class LearnHome extends StatelessWidget {
  const LearnHome({
    super.key,
    required this.controller,
    required this.sending,
    required this.level,
    required this.language,
    required this.onLevel,
    required this.onLanguage,
    required this.onSend,
    required this.onScan,
    required this.onQuiz,
    required this.onTopic,
  });

  final TextEditingController controller;
  final bool sending;
  final String level;
  final String language;
  final ValueChanged<String> onLevel;
  final ValueChanged<String> onLanguage;
  final VoidCallback onSend;
  final VoidCallback onScan;
  final VoidCallback onQuiz;
  final ValueChanged<LearnTopic> onTopic;

  @override
  Widget build(BuildContext context) {
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(AppSpace.page, AppSpace.lg, AppSpace.page, AppSpace.xxl),
      children: [
        Text('AutoLearn', style: AppText.small.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.4)),
        const SizedBox(height: AppSpace.sm),
        Text('What do you want\nto learn today?', style: AppText.h1.copyWith(fontSize: 30)),
        const SizedBox(height: AppSpace.xl),
        _PromptBox(
          controller: controller,
          sending: sending,
          level: level,
          language: language,
          onLevel: onLevel,
          onLanguage: onLanguage,
          onSend: onSend,
        ),
        const SizedBox(height: AppSpace.lg),
        // IntrinsicHeight: a stretched Row has no height to stretch to inside a ListView.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ToolCard(
                  dark: true,
                  icon: Icons.center_focus_strong_rounded,
                  title: 'Scan your car',
                  subtitle: 'Point your camera. AI finds the fault.',
                  onTap: onScan,
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: _ToolCard(
                  dark: false,
                  icon: Icons.quiz_rounded,
                  title: 'Take a quiz',
                  subtitle: 'Five questions. See how much you know.',
                  onTap: onQuiz,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        Text('Try asking', style: AppText.title.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: AppSpace.md),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [for (final t in kLearnTopics) _Suggestion(topic: t, onTap: () => onTopic(t))],
        ),
      ],
    );
  }
}

class _PromptBox extends StatelessWidget {
  const _PromptBox({
    required this.controller,
    required this.sending,
    required this.level,
    required this.language,
    required this.onLevel,
    required this.onLanguage,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final String level;
  final String language;
  final ValueChanged<String> onLevel;
  final ValueChanged<String> onLanguage;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.lg, AppSpace.md, AppSpace.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          TextField(
            controller: controller,
            minLines: 3,
            maxLines: 6,
            maxLength: 1500,
            textCapitalization: TextCapitalization.sentences,
            style: AppText.body.copyWith(color: AppColors.ink, fontSize: 17),
            decoration: const InputDecoration(
              hintText: 'Ask anything about cars, batteries, climate…',
              counterText: '',
              filled: false,
              isDense: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      OptionPill<String>(
                        icon: Icons.person_outline_rounded,
                        label: levelLabel(level),
                        value: level,
                        options: [for (final (v, l) in kLearnLevels) (v, l)],
                        onSelected: onLevel,
                      ),
                      const SizedBox(width: AppSpace.sm),
                      OptionPill<String>(
                        icon: Icons.translate_rounded,
                        label: language == 'Nigerian Pidgin' ? 'Pidgin' : language,
                        value: language,
                        options: [for (final l in kLearnLanguages) (l, l)],
                        onSelected: onLanguage,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              IconButton.filled(
                onPressed: sending ? null : onSend,
                style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                icon: const Icon(Icons.arrow_upward_rounded),
                tooltip: 'Ask',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String levelLabel(String value) {
  for (final (v, l) in kLearnLevels) {
    if (v == value) return l;
  }
  return value;
}

/// Small rounded button that opens a menu of choices (age band, language).
class OptionPill<T> extends StatelessWidget {
  const OptionPill({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.options,
    required this.onSelected,
  });

  final IconData icon;
  final String label;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      initialValue: value,
      onSelected: onSelected,
      itemBuilder: (_) => [for (final (v, l) in options) PopupMenuItem<T>(value: v, child: Text(l))],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: AppColors.canvas, borderRadius: BorderRadius.circular(AppRadius.pill)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.ink),
            const SizedBox(width: 6),
            Text(label, style: AppText.small.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700)),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({required this.dark, required this.icon, required this.title, required this.subtitle, required this.onTap});

  final bool dark;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : AppColors.ink;
    final muted = dark ? AppColors.onInkMuted : AppColors.muted;
    return Material(
      color: dark ? AppColors.ink : AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.surface),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpace.lg),
          decoration: dark
              ? null
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.surface),
                  border: Border.all(color: AppColors.line),
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: dark ? AppColors.inkRaised : AppColors.canvas,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: fg, size: 22),
              ),
              const SizedBox(height: AppSpace.xl),
              Text(title, style: AppText.h3.copyWith(color: fg)),
              const SizedBox(height: 4),
              Text(subtitle, style: AppText.small.copyWith(color: muted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Suggestion extends StatelessWidget {
  const _Suggestion({required this.topic, required this.onTap});

  final LearnTopic topic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const StadiumBorder(side: BorderSide(color: AppColors.line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(topic.icon, size: 18, color: AppColors.ink),
              const SizedBox(width: 8),
              Text(topic.title, style: AppText.small.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}
