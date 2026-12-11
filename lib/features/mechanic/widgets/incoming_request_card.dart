import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/geo.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import 'accept_job_sheet.dart';

/// A new job request with its countdown. The mechanic accepts (with a price
/// and arrival time) or declines.
class IncomingRequestCard extends StatelessWidget {
  const IncomingRequestCard({super.key, required this.job, this.workshop});

  /// Mechanics get 3 minutes to respond (set on the server).
  static const _responseWindowSeconds = 180;

  final ServiceRequest job;
  final WorkshopProfile? workshop;

  double? get _distanceKm {
    final w = workshop;
    return w == null ? null : haversineKm(w.baseLat, w.baseLng, job.pickupLat, job.pickupLng);
  }

  Future<void> _accept(BuildContext context) async {
    final res = await showAcceptJobSheet(context, job: job, minPriceKobo: workshop?.minPriceKobo, distanceKm: _distanceKm);
    if (res == null) return;
    try {
      await backend.respondToRequest(job.id, accept: true, quoteKobo: res.quoteKobo, etaMinutes: res.etaMinutes);
      if (context.mounted) showSnack(context, 'Accepted. Waiting for the driver to pay into escrow.');
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _decline(BuildContext context) async {
    try {
      await backend.respondToRequest(job.id, accept: false);
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final left = job.secondsToRespond;
    final km = _distanceKm;
    final budget = job.budgetKobo;
    final note = job.description ?? '';

    return AppSurface(
      padding: EdgeInsets.zero,
      selected: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(
            value: left / _responseWindowSeconds,
            minHeight: 4,
            color: AppColors.ink,
            backgroundColor: AppColors.line,
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(job.serviceType, style: AppText.h3)),
                    Text(
                      '${formatCountdown(left)} left',
                      style: AppText.small.copyWith(color: AppColors.alert, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.sm),
                  Text('"$note"', style: AppText.body.copyWith(color: AppColors.ink)),
                ],
                const SizedBox(height: 10),
                _Fact(icon: Icons.place_outlined, text: job.pickupAddress),
                if (km != null) _Fact(icon: Icons.route_rounded, text: formatKmAway(km)),
                if (budget != null) _Fact(icon: Icons.payments_outlined, text: 'Budget ${formatNaira(budget)}', strong: true),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(onPressed: () => _decline(context), child: const Text('Decline')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        style: ButtonKind.accent.style.copyWith(minimumSize: const WidgetStatePropertyAll(Size.fromHeight(50))),
                        onPressed: () => _accept(context),
                        child: const Text('Accept'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text, this.strong = false});

  final IconData icon;
  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: strong ? AppText.small.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700) : AppText.small,
            ),
          ),
        ],
      ),
    );
  }
}
