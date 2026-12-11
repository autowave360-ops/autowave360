import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../data/models/models.dart';

/// One driver review of a mechanic.
class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final r = review;
    final comment = r.comment ?? '';
    return Padding(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(r.reviewer, style: AppText.title.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(width: AppSpace.sm),
              Stars(rating: r.rating.toDouble(), size: 14),
              const Spacer(),
              Text(timeAgo(r.createdAt), style: AppText.small),
            ],
          ),
          if (r.serviceType != null) Text(r.serviceType!, style: AppText.small),
          if (comment.isNotEmpty) ...[const SizedBox(height: 6), Text(comment, style: AppText.body)],
        ],
      ),
    );
  }
}
