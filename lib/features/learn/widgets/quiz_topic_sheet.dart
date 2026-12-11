import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/learn_options.dart';

/// Bottom sheet to choose what the quiz is about. Resolves to the topic name,
/// an empty string for "Surprise me", or null if dismissed.
Future<String?> showQuizTopicSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(AppSpace.page, 0, AppSpace.page, AppSpace.sm),
              child: Text('Quiz me on…', style: AppText.h2),
            ),
            ListRow(
              leading: const IconBadge(Icons.auto_awesome_rounded, color: Colors.white, background: AppColors.ink),
              title: 'Surprise me',
              subtitle: 'A mix of everything',
              onTap: () => Navigator.pop(ctx, ''),
            ),
            for (final t in kLearnTopics)
              ListRow(leading: IconBadge(t.icon), title: t.title, onTap: () => Navigator.pop(ctx, t.title)),
          ],
        ),
      ),
    ),
  );
}
