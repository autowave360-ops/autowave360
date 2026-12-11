import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';

/// Explains escrow before the driver pays. Resolves to true to pay.
Future<bool> showPayEscrowSheet(BuildContext context, {required int amountKobo, required String mechanicName}) async {
  final ok = await showAppSheet<bool>(context, _PayEscrowSheet(amountKobo: amountKobo, mechanicName: mechanicName));
  return ok == true;
}

class _PayEscrowSheet extends StatelessWidget {
  const _PayEscrowSheet({required this.amountKobo, required this.mechanicName});

  final int amountKobo;
  final String mechanicName;

  @override
  Widget build(BuildContext context) {
    final amount = formatNaira(amountKobo);
    return SheetBody(
      title: 'Pay $amount into escrow',
      children: [
        const _Step(icon: Icons.account_balance_wallet_rounded, text: 'The money leaves your AutoWave wallet now.'),
        _Step(icon: Icons.lock_rounded, text: 'AutoWave holds it. $mechanicName sees it\'s paid but can\'t take it yet.'),
        const _Step(icon: Icons.check_circle_rounded, text: 'When the job is done, you confirm and it\'s released.'),
        const _Step(icon: Icons.undo_rounded, text: 'If the job is cancelled before work starts, you get it all back.'),
        const SizedBox(height: AppSpace.lg),
        ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text('Pay $amount')),
        const SizedBox(height: AppSpace.xs),
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Not now')),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.go),
          const SizedBox(width: AppSpace.md),
          Expanded(child: Text(text, style: AppText.body)),
        ],
      ),
    );
  }
}
