import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../data/models/models.dart';

/// One mechanic in the search results: who, how good, how far, from how much.
class MechanicListTile extends StatelessWidget {
  const MechanicListTile({super.key, required this.mechanic, required this.onTap});

  final MechanicSummary mechanic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = mechanic;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InitialsAvatar(name: m.businessName, size: 48),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.businessName, style: AppText.title.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  RatingInline(average: m.ratingAvg, count: m.ratingCount),
                  const SizedBox(height: 3),
                  Text('${formatKmAway(m.distanceKm)}, ${m.jobsCompleted} jobs done', style: AppText.small),
                  const SizedBox(height: 6),
                  Text(
                    m.services.join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.small.copyWith(color: AppColors.body),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('from', style: AppText.small.copyWith(fontSize: 12)),
                Text(formatNaira(m.minPriceKobo), style: AppText.price),
                if (!m.withinBudget) ...[
                  const SizedBox(height: 6),
                  const StatusPill('Above budget', tone: Tone.danger),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
