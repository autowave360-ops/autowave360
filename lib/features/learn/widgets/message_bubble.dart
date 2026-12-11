import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/models.dart';

/// A chat message. The learner's messages are black pills on the right; the
/// tutor answers as plain text on the page with a small logo, so long
/// answers read like an article instead of a speech bubble.
class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.message});

  final LearnMessage message;

  @override
  Widget build(BuildContext context) {
    if (!message.fromUser) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TutorMark(),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: SelectableText(message.content, style: AppText.body.copyWith(color: AppColors.ink, height: 1.55, fontSize: 15.5)),
              ),
            ),
          ],
        ),
      );
    }
    const r = Radius.circular(20);
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpace.lg, left: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: const BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.only(topLeft: r, topRight: r, bottomLeft: r, bottomRight: Radius.circular(6)),
        ),
        child: SelectableText(message.content, style: AppText.body.copyWith(color: Colors.white, height: 1.45)),
      ),
    );
  }
}

/// The tutor's little round logo.
class TutorMark extends StatelessWidget {
  const TutorMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
      child: const Icon(Icons.waves_rounded, color: Colors.white, size: 17),
    );
  }
}

/// Placeholder while the tutor is answering.
class TypingBubble extends StatelessWidget {
  const TypingBubble({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.lg),
      child: Row(
        children: [
          const TutorMark(),
          const SizedBox(width: AppSpace.md),
          const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 10),
          Text('Thinking…', style: AppText.small),
        ],
      ),
    );
  }
}
