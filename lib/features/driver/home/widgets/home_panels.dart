import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../data/models/models.dart';

/// Budget presets in kobo. `null` means any price.
const kBudgetPresets = <int?>[500000, 1000000, 1500000, 2500000, 5000000, null];

/// The icon for each service a mechanic can offer.
IconData serviceIcon(String service) => switch (service) {
      'Engine repair' => Icons.settings_rounded,
      'Battery & electrics' => Icons.battery_charging_full_rounded,
      'Brakes' => Icons.stop_circle_outlined,
      'Tyres & vulcanising' => Icons.tire_repair_rounded,
      'Towing' => Icons.local_shipping_rounded,
      'AC & cooling' => Icons.ac_unit_rounded,
      'Diagnostics' => Icons.troubleshoot_rounded,
      'Oil change' => Icons.oil_barrel_rounded,
      _ => Icons.build_rounded,
    };

/// Short name for a service tile.
String serviceShortName(String service) => switch (service) {
      'Battery & electrics' => 'Battery',
      'Tyres & vulcanising' => 'Tyres',
      'General repair' => 'General repair',
      _ => service,
    };

/// A white card over the map or page.
class FloatingCard extends StatelessWidget {
  const FloatingCard({super.key, required this.child, this.padding = const EdgeInsets.all(AppSpace.lg)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.surface)),
      child: child,
    );
  }
}

/// Rounded map preview with a label chip and an expand button. The map
/// itself is passed in; this adds the frame and the overlays.
class MapPreviewCard extends StatelessWidget {
  const MapPreviewCard({super.key, required this.map, required this.label, required this.onExpand, this.height = 230});

  final Widget map;
  final String label;
  final VoidCallback onExpand;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.surface),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: map),
            Positioned(
              left: AppSpace.md,
              top: AppSpace.md,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.pill)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.circle, size: 9, color: AppColors.ink),
                    const SizedBox(width: 8),
                    Text(label, style: AppText.small.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
            Positioned(
              right: AppSpace.md,
              bottom: AppSpace.md,
              child: RoundIconButton(icon: Icons.open_in_full_rounded, tooltip: 'Open map', size: 44, dark: true, onTap: onExpand),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Scan your car with AI" card.
class ScanPromoCard extends StatelessWidget {
  const ScanPromoCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.surface),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: AppColors.canvas, borderRadius: BorderRadius.circular(AppRadius.pill)),
                      child: Text('AI', style: AppText.small.copyWith(color: AppColors.ink, fontWeight: FontWeight.w800, fontSize: 12)),
                    ),
                    const SizedBox(height: AppSpace.md),
                    Text('Scan your car', style: AppText.h2),
                    const SizedBox(height: 4),
                    Text('Point your camera and find out what\'s wrong before you call anyone.', style: AppText.small),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.lg),
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
                child: const Icon(Icons.center_focus_strong_rounded, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Live status of the mechanic who's coming: big ETA, or "arrived".
class MechanicStatusPanel extends StatelessWidget {
  const MechanicStatusPanel({super.key, required this.request, this.mechanicName, required this.onOpen});

  final ServiceRequest request;
  final String? mechanicName;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final arrived = r.status == RequestStatus.arrived;
    final onTheWay = r.status == RequestStatus.enRoute;
    final waiting = r.status == RequestStatus.accepted;

    final String big;
    final String label;
    if (arrived) {
      big = 'Arrived';
      label = '${mechanicName ?? 'Your mechanic'} is at your car';
    } else if (onTheWay) {
      big = r.etaSeconds == null ? 'On the way' : formatEta(r.etaSeconds);
      label = r.distanceMeters == null
          ? '${mechanicName ?? 'Your mechanic'} is heading to you'
          : '${mechanicName ?? 'Your mechanic'} · ${formatDistance(r.distanceMeters)} away';
    } else if (waiting) {
      big = 'Accepted';
      label = r.paymentStatus == PaymentStatus.unpaid ? 'Pay into escrow to lock it in' : 'Waiting for them to set off';
    } else {
      big = 'In progress';
      label = r.serviceType;
    }

    return FloatingCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
                child: Icon(arrived ? Icons.check_rounded : Icons.directions_car_filled_rounded, color: Colors.white),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(big, style: AppText.h2.copyWith(fontSize: 26)),
                    const SizedBox(height: 2),
                    Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.small),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          ElevatedButton(
            onPressed: onOpen,
            child: Text(waiting && r.paymentStatus == PaymentStatus.unpaid ? 'Pay and track' : 'Open tracking'),
          ),
        ],
      ),
    );
  }
}
