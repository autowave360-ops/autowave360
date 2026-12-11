import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../data/models/models.dart';

/// Four facts side by side: rating, jobs, experience, distance.
class MechanicStats extends StatelessWidget {
  const MechanicStats({super.key, required this.mechanic});

  final MechanicSummary mechanic;

  @override
  Widget build(BuildContext context) {
    final m = mechanic;
    final rated = m.ratingCount > 0;
    return AppSurface(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _Stat(
              value: rated ? m.ratingAvg.toStringAsFixed(1) : 'New',
              label: rated ? '${m.ratingCount} reviews' : 'no reviews yet',
              star: rated,
            ),
            const VerticalDivider(width: 1),
            _Stat(value: '${m.jobsCompleted}', label: 'jobs done'),
            const VerticalDivider(width: 1),
            _Stat(value: '${m.yearsExperience} yrs', label: 'experience'),
            const VerticalDivider(width: 1),
            _Stat(value: formatDistance(m.distanceKm * 1000), label: 'away'),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.star = false});

  final String value;
  final String label;
  final bool star;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (star) const Icon(Icons.star_rounded, size: 17, color: AppColors.star),
              Text(value, style: AppText.title.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: AppText.small.copyWith(fontSize: 12)),
        ],
      ),
    );
  }
}
