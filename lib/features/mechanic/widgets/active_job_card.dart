import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_map.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import '../services/location_publisher.dart';

/// The job the mechanic is on: where, who, whether it's paid, and one button
/// for the next step (start trip → arrived → start work → complete).
class ActiveJobCard extends StatefulWidget {
  const ActiveJobCard({super.key, required this.job});

  final ServiceRequest job;

  @override
  State<ActiveJobCard> createState() => _ActiveJobCardState();
}

class _ActiveJobCardState extends State<ActiveJobCard> {
  Counterpart? _driver;

  @override
  void initState() {
    super.initState();
    _loadDriver();
  }

  Future<void> _loadDriver() async {
    try {
      final c = await backend.counterpart(widget.job.id);
      if (mounted) setState(() => _driver = c);
    } catch (_) {
      // Shows "Driver" until it loads.
    }
  }

  Future<void> _advance(RequestStatus next) async {
    if (next == RequestStatus.enRoute) {
      final ok = await LocationPublisher.instance.ensurePermission();
      if (!ok && mounted) showSnack(context, 'Allow location so the driver can see you coming.');
    }
    await backend.updateJobStatus(widget.job.id, next);
  }

  Future<void> _cancel() async {
    final ok = await confirmAction(
      context,
      title: 'Cancel this job?',
      message: 'The driver is told straight away and gets any payment back. Cancelling often can lower your ranking.',
      confirmLabel: 'Cancel job',
      cancelLabel: 'Keep job',
      destructive: true,
    );
    if (!ok) return;
    try {
      await backend.cancelRequest(widget.job.id, reason: 'Cancelled by the mechanic');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  void _call(String phone) => launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(' ', '')));

  void _directions() {
    final j = widget.job;
    launchUrl(
      Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${j.pickupLat},${j.pickupLng}&travelmode=driving'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.job;
    final paid = j.paymentStatus == PaymentStatus.held;
    final price = formatNaira(j.quotedPriceKobo ?? 0);
    final phone = _driver?.phone;

    final (String? actionLabel, RequestStatus? next) = switch (j.status) {
      RequestStatus.accepted => ('Start trip', RequestStatus.enRoute),
      RequestStatus.enRoute => ('I\'ve arrived', RequestStatus.arrived),
      RequestStatus.arrived => ('Start work', RequestStatus.inProgress),
      RequestStatus.inProgress => ('Mark job complete', RequestStatus.completed),
      _ => (null, null),
    };
    final stage = switch (j.status) {
      RequestStatus.accepted => 'Accepted',
      RequestStatus.enRoute => 'On your way, sharing location',
      RequestStatus.arrived => 'At the car',
      RequestStatus.inProgress => 'Working',
      RequestStatus.completed => 'Done, waiting for the driver to confirm',
      _ => '',
    };
    final waitingForPayment = j.status == RequestStatus.arrived && !paid;

    return AppSurface(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 130,
            child: AppMap(center: j.pickup, zoom: 14.5, interactive: false, pins: [MapPin(j.pickup, PinKind.you)]),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(stage, style: AppText.small.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(j.serviceType, style: AppText.h3),
                const SizedBox(height: 2),
                Text(j.pickupAddress, style: AppText.small),
                const SizedBox(height: AppSpace.md),
                Row(
                  children: [
                    InitialsAvatar(name: _driver?.name ?? 'D', size: 40, background: AppColors.canvas),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_driver?.name ?? 'Driver', style: AppText.title.copyWith(fontWeight: FontWeight.w700)),
                          if (phone != null) Text(phone, style: AppText.small),
                        ],
                      ),
                    ),
                    if (phone != null)
                      IconButton.filled(
                        tooltip: 'Call driver',
                        onPressed: () => _call(phone),
                        style: IconButton.styleFrom(backgroundColor: AppColors.goSoft, foregroundColor: AppColors.go),
                        icon: const Icon(Icons.call_rounded),
                      ),
                    if (j.status == RequestStatus.accepted || j.status == RequestStatus.enRoute) ...[
                      const SizedBox(width: 6),
                      IconButton.filled(
                        tooltip: 'Directions',
                        onPressed: _directions,
                        style: IconButton.styleFrom(backgroundColor: AppColors.canvas, foregroundColor: AppColors.ink),
                        icon: const Icon(Icons.navigation_rounded),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                Callout(
                  tone: paid ? Tone.success : Tone.brand,
                  icon: paid ? Icons.verified_user_rounded : Icons.hourglass_top_rounded,
                  message: paid ? '$price secured in escrow' : 'Waiting for the driver to pay $price',
                ),
                if (actionLabel != null && next != null) ...[
                  const SizedBox(height: AppSpace.md),
                  BusyButton(
                    label: waitingForPayment ? 'Start work (waiting for payment)' : actionLabel,
                    kind: next == RequestStatus.completed ? ButtonKind.success : ButtonKind.primary,
                    onPressed: waitingForPayment ? null : () => _advance(next),
                  ),
                ],
                if (j.canCancel) ...[
                  const SizedBox(height: AppSpace.xs),
                  TextButton(
                    onPressed: _cancel,
                    style: TextButton.styleFrom(foregroundColor: AppColors.alert),
                    child: const Text('Cancel job'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
