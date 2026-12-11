import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../data/models/models.dart';

/// Black strip on the home screen while a request is in progress. Tapping it
/// opens the tracking screen.
class ActiveRequestBanner extends StatelessWidget {
  const ActiveRequestBanner({super.key, required this.request, required this.onTap});

  final ServiceRequest request;
  final VoidCallback onTap;

  String get _headline {
    final r = request;
    return switch (r.status) {
      RequestStatus.requested => 'Waiting for the mechanic to respond',
      RequestStatus.accepted =>
        r.paymentStatus == PaymentStatus.unpaid ? 'Accepted. Pay into escrow to lock it in' : 'Your mechanic accepted',
      RequestStatus.enRoute => r.etaSeconds == null ? 'Your mechanic is on the way' : 'On the way, ${formatEta(r.etaSeconds)}',
      RequestStatus.arrived => 'Your mechanic has arrived',
      RequestStatus.inProgress => 'Work in progress',
      RequestStatus.completed => 'Job done. Confirm to release payment',
      _ => 'Request in progress',
    };
  }

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      color: AppColors.ink,
      onTap: onTap,
      child: Row(
        children: [
          const IconBadge(Icons.directions_car_filled_rounded, color: Colors.white, background: AppColors.inkRaised),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_headline, style: AppText.title.copyWith(fontWeight: FontWeight.w700, color: Colors.white)),
                const SizedBox(height: 2),
                Text(request.serviceType, style: AppText.small.copyWith(color: AppColors.onInkMuted)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.white),
        ],
      ),
    );
  }
}
