import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../data/models/models.dart';

/// Where the driver's money is in the escrow cycle, with the next action:
/// unpaid → pay; held → release (or report a problem) once the job is done.
class EscrowStatus extends StatelessWidget {
  const EscrowStatus({
    super.key,
    required this.request,
    required this.priceKobo,
    required this.onPay,
    required this.onRelease,
    required this.onDispute,
  });

  final ServiceRequest request;
  final int priceKobo;
  final VoidCallback onPay;
  final Future<void> Function() onRelease;
  final VoidCallback onDispute;

  @override
  Widget build(BuildContext context) {
    final price = formatNaira(priceKobo);
    final done = request.status == RequestStatus.completed;

    return switch (request.paymentStatus) {
      PaymentStatus.unpaid => Callout(
          tone: Tone.brand,
          title: 'Mechanic\'s price',
          trailing: Text(price, style: AppText.price.copyWith(fontSize: 18)),
          message: 'Pay into escrow so work can start. The mechanic gets the money only after you confirm the job is done.',
          child: ElevatedButton.icon(
            onPressed: onPay,
            icon: const Icon(Icons.lock_rounded, size: 18),
            label: Text('Pay $price securely'),
          ),
        ),
      PaymentStatus.held => Callout(
          tone: Tone.success,
          icon: Icons.verified_user_rounded,
          title: '$price held in escrow',
          message: done
              ? 'Happy with the work? Release the payment to your mechanic.'
              : 'The mechanic can see it\'s paid, but can\'t take it until you confirm the job is done.',
          child: done
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    BusyButton(label: 'Confirm job and release $price', kind: ButtonKind.success, onPressed: onRelease),
                    TextButton(
                      onPressed: onDispute,
                      style: TextButton.styleFrom(foregroundColor: AppColors.alert),
                      child: const Text('Report a problem'),
                    ),
                  ],
                )
              : null,
        ),
      PaymentStatus.released => KeyValueRow('Paid to mechanic', price, strong: true),
      PaymentStatus.refunded => KeyValueRow('Refunded to your wallet', price, strong: true, valueColor: AppColors.go),
      PaymentStatus.disputed => Callout(
          tone: Tone.danger,
          icon: Icons.report_outlined,
          message: '$price is on hold while we review your report. We\'ll contact you within 24 hours.',
        ),
    };
  }
}
