import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';

/// A finished, declined, missed or cancelled job in the mechanic's history,
/// as its own rounded card.
class JobHistoryRow extends StatelessWidget {
  const JobHistoryRow({super.key, required this.job});

  final ServiceRequest job;

  @override
  Widget build(BuildContext context) {
    final (String label, Tone tone) = switch (job.status) {
      RequestStatus.completed => switch (job.paymentStatus) {
          PaymentStatus.released => ('Paid', Tone.success),
          PaymentStatus.disputed => ('Disputed', Tone.danger),
          _ => ('Done', Tone.success),
        },
      RequestStatus.rejected => ('Declined', Tone.quiet),
      RequestStatus.expired => ('Missed', Tone.danger),
      RequestStatus.cancelled => ('Cancelled', Tone.quiet),
      _ => ('', Tone.quiet),
    };
    final price = job.quotedPriceKobo;
    return ItemCard(
      icon: job.status == RequestStatus.completed ? Icons.check_rounded : Icons.history_rounded,
      title: job.serviceType,
      subtitle: formatDateTime(job.createdAt),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (price != null && job.status == RequestStatus.completed)
            Text(formatNaira(price), style: AppText.title.copyWith(fontWeight: FontWeight.w800)),
          if (label.isNotEmpty) ...[
            if (price != null && job.status == RequestStatus.completed) const SizedBox(height: 4),
            StatusPill(label, tone: tone),
          ],
        ],
      ),
    );
  }
}
