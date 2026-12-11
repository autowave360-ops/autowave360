import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';

typedef ReviewDraft = ({int rating, String comment});

/// Star rating and an optional comment. Resolves to null if dismissed.
Future<ReviewDraft?> showReviewSheet(BuildContext context, {required String mechanicName}) {
  return showAppSheet<ReviewDraft>(context, _ReviewSheet(mechanicName: mechanicName));
}

class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet({required this.mechanicName});

  final String mechanicName;

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  int _rating = 0;
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SheetBody(
      title: 'How was ${widget.mechanicName}?',
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (i) {
            final on = _rating > i;
            return IconButton(
              tooltip: '${i + 1} star${i == 0 ? '' : 's'}',
              onPressed: () => setState(() => _rating = i + 1),
              iconSize: 42,
              icon: Icon(on ? Icons.star_rounded : Icons.star_outline_rounded, color: AppColors.star),
            );
          }),
        ),
        const SizedBox(height: AppSpace.sm),
        TextField(
          controller: _comment,
          maxLines: 3,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Tell other drivers about the service (optional)',
            fillColor: AppColors.canvas,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        ElevatedButton(
          onPressed: _rating == 0 ? null : () => Navigator.pop(context, (rating: _rating, comment: _comment.text.trim())),
          child: const Text('Submit review'),
        ),
      ],
    );
  }
}
