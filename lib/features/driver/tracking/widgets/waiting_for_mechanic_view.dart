import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../data/models/models.dart';

/// The 3-minute window while the mechanic decides. The countdown is the
/// hero: it tells the driver exactly how long they'll wait at most.
class WaitingForMechanicView extends StatelessWidget {
  const WaitingForMechanicView({super.key, required this.request, required this.onCancel});

  final ServiceRequest request;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final left = request.secondsToRespond;
    return Scaffold(
      appBar: AppBar(title: const Text('Your request')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const Center(
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: CircularProgressIndicator(strokeWidth: 5, color: AppColors.ink, backgroundColor: AppColors.line),
                ),
              ),
              const SizedBox(height: 28),
              const Text('Waiting for the mechanic', textAlign: TextAlign.center, style: AppText.h2),
              const SizedBox(height: AppSpace.sm),
              Text(
                'They\'ll accept and send you a price.',
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              Text(
                left > 0 ? formatCountdown(left) : 'Checking…',
                textAlign: TextAlign.center,
                style: AppText.figure,
              ),
              const SizedBox(height: 28),
              GroupedList(
                children: [
                  ListRow(
                    leading: const IconBadge(Icons.place_rounded),
                    title: request.serviceType,
                    subtitle: request.pickupAddress,
                  ),
                ],
              ),
              const Spacer(),
              OutlinedButton(onPressed: onCancel, child: const Text('Cancel request')),
            ],
          ),
        ),
      ),
    );
  }
}
