import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import 'recycling_icon.dart';

/// An item type the driver can recycle, with its indicative price.
class RecyclingRateRow extends StatelessWidget {
  const RecyclingRateRow({super.key, required this.rate, required this.onTap});

  final RecyclingRate rate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListRow(
      leading: IconBadge(recyclingIcon(rate.itemType), color: AppColors.go, background: AppColors.goSoft),
      title: rate.label,
      subtitle: rate.description,
      onTap: onTap,
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(formatNaira(rate.rateKobo), style: AppText.price.copyWith(color: AppColors.go, fontSize: 15)),
          Text(rate.perUnitLabel, style: AppText.small.copyWith(fontSize: 12)),
        ],
      ),
    );
  }
}

/// One of the driver's recycling requests and where it is.
class RecyclingRequestRow extends StatelessWidget {
  const RecyclingRequestRow({super.key, required this.request, required this.rate, required this.onCancel});

  final RecyclingRequest request;

  /// The matching rate, for the label and unit. Null if the item was retired.
  final RecyclingRate? rate;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final (String status, Tone tone) = switch (r.status) {
      'submitted' => ('Received', Tone.neutral),
      'scheduled' => ('Scheduled', Tone.brand),
      'collected' => ('Collected', Tone.success),
      'paid' => ('Paid', Tone.success),
      _ => ('Cancelled', Tone.quiet),
    };
    final unit = rate == null ? '' : (rate!.unit == 'unit' ? '×' : rate!.unit);
    final title = '${formatQuantity(r.quantity)} $unit ${rate?.label ?? r.itemType}'.replaceAll('  ', ' ');
    final detail = [
      r.method == 'pickup' ? 'Pickup' : 'Drop-off at ${r.centreName ?? 'centre'}',
      if (r.preferredDate != null) formatDate(r.preferredDate!),
      'about ${formatNaira(r.estimatedValueKobo)}',
    ].join(', ');

    return ListRow(
      leading: IconBadge(recyclingIcon(r.itemType), color: AppColors.muted),
      title: title,
      subtitle: detail,
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          StatusPill(status, tone: tone),
          if (r.canCancel)
            TextButton(
              onPressed: onCancel,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.alert,
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Cancel', style: TextStyle(fontSize: 13)),
            ),
        ],
      ),
    );
  }
}

/// A drop-off centre: name, address and opening hours.
class RecyclingCentreRow extends StatelessWidget {
  const RecyclingCentreRow({super.key, required this.centre});

  final RecyclingCentre centre;

  @override
  Widget build(BuildContext context) {
    final hours = centre.hours;
    return ListRow(
      leading: const IconBadge(Icons.storefront_rounded),
      title: centre.name,
      subtitle: hours == null ? centre.address : '${centre.address}\n$hours',
    );
  }
}
