import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Five stars, with halves.
class Stars extends StatelessWidget {
  const Stars({super.key, required this.rating, this.size = 16});

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final v = rating - i;
        final icon = v >= 0.75 ? Icons.star_rounded : (v >= 0.25 ? Icons.star_half_rounded : Icons.star_outline_rounded);
        return Icon(icon, size: size, color: AppColors.star);
      }),
    );
  }
}

/// "★ 4.8 (126 reviews)" on one line, or "New on AutoWave".
class RatingInline extends StatelessWidget {
  const RatingInline({super.key, required this.average, required this.count});

  final double average;
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count == 0) {
      return Text('New on AutoWave', style: AppText.small.copyWith(color: AppColors.go, fontWeight: FontWeight.w600));
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 16, color: AppColors.star),
        const SizedBox(width: 3),
        Text(average.toStringAsFixed(1), style: AppText.small.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700)),
        const SizedBox(width: 4),
        Text('($count ${count == 1 ? 'review' : 'reviews'})', style: AppText.small),
      ],
    );
  }
}
