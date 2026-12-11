import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';

/// The three escrow steps, told from the driver's or the mechanic's side.
class EscrowExplainer extends StatelessWidget {
  const EscrowExplainer({super.key, required this.forMechanic});

  final bool forMechanic;

  static const _driverSteps = [
    ('You pay into escrow', 'After the mechanic accepts and sets a price.'),
    ('AutoWave holds it', 'The mechanic sees it\'s paid but can\'t take it yet.'),
    ('You confirm the job', 'Only then is the money released. Cancelled before work starts? Full refund.'),
  ];

  static const _mechanicSteps = [
    ('Driver pays into escrow', 'You see the money is secured before you start work.'),
    ('You finish the job', 'Mark it complete in your jobs.'),
    (
      'Driver confirms',
      'The money moves to your available balance. If they don\'t respond, it\'s released automatically after 48 hours.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final steps = forMechanic ? _mechanicSteps : _driverSteps;
    return AppSurface(
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.lg, AppSpace.lg, AppSpace.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.goSoft, shape: BoxShape.circle),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.go),
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(steps[i].$1, style: AppText.title.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 1),
                        Text(steps[i].$2, style: AppText.small),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
