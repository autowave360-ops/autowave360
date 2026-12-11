import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';

/// One piece of wallet activity, as its own rounded card. Money in has a plus
/// sign.
class TransactionRow extends StatelessWidget {
  const TransactionRow({super.key, required this.transaction});

  final WalletTxn transaction;

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final (IconData icon, String title) = switch (t.kind) {
      'topup' => (Icons.add_card_rounded, 'Added money'),
      'test_topup' => (Icons.science_outlined, 'Test money'),
      'escrow_hold' => (Icons.lock_rounded, 'Paid into escrow'),
      'escrow_release' => t.amountKobo >= 0
          ? (Icons.payments_rounded, 'Job payment received')
          : (Icons.check_circle_rounded, 'Paid to mechanic'),
      'escrow_refund' => (Icons.undo_rounded, 'Refund'),
      'escrow_incoming' => (Icons.hourglass_top_rounded, 'Waiting for driver to confirm'),
      'withdrawal' => (Icons.south_west_rounded, 'Withdrawal'),
      'withdrawal_reversal' => (Icons.undo_rounded, 'Withdrawal returned'),
      'recycling_payout' => (Icons.recycling_rounded, 'Recycling payment'),
      _ => (Icons.swap_horiz_rounded, 'Transaction'),
    };
    final incoming = t.amountKobo > 0;
    final amount = t.amountKobo == 0
        ? ''
        : (incoming ? '+${formatNaira(t.amountKobo)}' : '−${formatNaira(-t.amountKobo)}');
    final detail = [
      if ((t.description ?? '').isNotEmpty) t.description!,
      formatDateTime(t.createdAt),
    ].join(', ');

    return ItemCard(
      icon: icon,
      title: title,
      subtitle: detail,
      trailing: Text(amount, style: AppText.title.copyWith(fontWeight: FontWeight.w800, fontSize: 16)),
    );
  }
}
