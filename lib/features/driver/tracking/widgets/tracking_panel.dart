import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../data/models/models.dart';
import 'escrow_status.dart';

/// White panel over the live map: status, ETA, the mechanic, and the money.
class TrackingPanel extends StatelessWidget {
  const TrackingPanel({
    super.key,
    required this.request,
    required this.mechanic,
    required this.etaSeconds,
    required this.etaMeters,
    required this.mechanicOnMap,
    required this.reviewed,
    required this.onCall,
    required this.onPay,
    required this.onRelease,
    required this.onDispute,
    required this.onReview,
    required this.onCancel,
  });

  final ServiceRequest request;
  final Counterpart? mechanic;
  final int? etaSeconds;
  final int? etaMeters;

  /// False while en route but before the first GPS fix arrives.
  final bool mechanicOnMap;
  final bool reviewed;
  final VoidCallback onCall;
  final VoidCallback onPay;
  final Future<void> Function() onRelease;
  final VoidCallback onDispute;
  final VoidCallback onReview;
  final VoidCallback onCancel;

  String get _headline {
    final paid = request.paymentStatus == PaymentStatus.held;
    return switch (request.status) {
      RequestStatus.accepted => 'Request accepted',
      RequestStatus.enRoute => 'On the way to you',
      RequestStatus.arrived => paid ? 'Your mechanic has arrived' : 'Arrived. Pay to let work start',
      RequestStatus.inProgress => 'Work in progress',
      RequestStatus.completed => 'Job complete',
      _ => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    final r = request;
    final showEta = r.status == RequestStatus.accepted || r.status == RequestStatus.enRoute;
    final released = r.status == RequestStatus.completed && r.paymentStatus == PaymentStatus.released;
    final price = r.quotedPriceKobo;
    final name = mechanic?.name ?? 'Your mechanic';
    final phone = mechanic?.phone;

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.62),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        boxShadow: [BoxShadow(color: Color(0x1F000000), blurRadius: 20, offset: Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpace.page, 20, AppSpace.page, AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_headline, style: AppText.small.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              if (showEta) _EtaLine(request: r, etaSeconds: etaSeconds, etaMeters: etaMeters) else Text(r.serviceType, style: AppText.h2),
              const SizedBox(height: AppSpace.lg),
              Row(
                children: [
                  InitialsAvatar(name: name, size: 46),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: AppText.title.copyWith(fontWeight: FontWeight.w700)),
                        Text(r.serviceType, style: AppText.small),
                      ],
                    ),
                  ),
                  if (phone != null && r.status != RequestStatus.completed)
                    IconButton.filled(
                      onPressed: onCall,
                      style: IconButton.styleFrom(backgroundColor: AppColors.goSoft, foregroundColor: AppColors.go),
                      icon: const Icon(Icons.call_rounded),
                      tooltip: 'Call $name',
                    ),
                ],
              ),
              if (price != null) ...[
                const SizedBox(height: AppSpace.lg),
                EscrowStatus(request: r, priceKobo: price, onPay: onPay, onRelease: onRelease, onDispute: onDispute),
              ],
              if (!mechanicOnMap && r.status == RequestStatus.enRoute) ...[
                const SizedBox(height: 10),
                Text('Finding your mechanic on the map…', style: AppText.small),
              ],
              if (released) ...[
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: reviewed ? null : onReview,
                  child: Text(reviewed ? 'Thanks for your review' : 'Rate your mechanic'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).popUntil((x) => x.isFirst),
                  child: const Text('Back to home'),
                ),
              ],
              if (r.canCancel) ...[
                const SizedBox(height: 10),
                TextButton(
                  onPressed: onCancel,
                  style: TextButton.styleFrom(foregroundColor: AppColors.alert),
                  child: const Text('Cancel request'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "8 min  away, 2.1 km" with the minutes as the big figure.
class _EtaLine extends StatelessWidget {
  const _EtaLine({required this.request, required this.etaSeconds, required this.etaMeters});

  final ServiceRequest request;
  final int? etaSeconds;
  final int? etaMeters;

  @override
  Widget build(BuildContext context) {
    final meters = etaMeters ?? request.distanceMeters;
    final note = [
      request.status == RequestStatus.accepted ? 'their estimate' : 'away',
      if (meters != null) formatDistance(meters),
    ].join(', ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(child: Text(formatEta(etaSeconds ?? request.etaSeconds), style: AppText.figure)),
        const SizedBox(width: 10),
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Text(note, style: AppText.small),
        ),
      ],
    );
  }
}
