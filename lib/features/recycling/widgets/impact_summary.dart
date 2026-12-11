import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';

/// The driver's recycling so far: CO₂ saved is the headline, money earned
/// and requests made sit underneath.
class ImpactSummary extends StatelessWidget {
  const ImpactSummary({super.key, required this.impact});

  final RecyclingImpact impact;

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your impact', style: AppText.small),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatQuantity(impact.co2Kg), style: AppText.figure.copyWith(color: AppColors.go, fontSize: 40)),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('kg CO₂ kept out of the air', style: AppText.title.copyWith(color: AppColors.go)),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          const Divider(),
          const SizedBox(height: AppSpace.md),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(child: _Figure(label: 'Earned', value: formatNaira(impact.paidKobo))),
                const VerticalDivider(width: AppSpace.xl),
                Expanded(child: _Figure(label: 'Requests', value: '${impact.items}')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.small),
        Text(value, style: AppText.price.copyWith(fontSize: 18)),
      ],
    );
  }
}
