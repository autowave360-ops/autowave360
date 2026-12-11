import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';

const _minTopUpKobo = 10000; // ₦100
const _maxTopUpKobo = 50000000; // ₦500,000
const _quickAmountsNaira = [5000, 10000, 20000, 50000];

/// Add money through Paystack (or test money before Paystack is live).
/// Resolves to true if the balance went up.
Future<bool> showTopUpSheet(BuildContext context, WalletSummary summary, {int? suggestedKobo}) async {
  final added = await showAppSheet<bool>(context, _TopUpSheet(summary: summary, suggestedKobo: suggestedKobo));
  return added == true;
}

class _TopUpSheet extends StatefulWidget {
  const _TopUpSheet({required this.summary, this.suggestedKobo});

  final WalletSummary summary;
  final int? suggestedKobo;

  @override
  State<_TopUpSheet> createState() => _TopUpSheetState();
}

class _TopUpSheetState extends State<_TopUpSheet> {
  late final _amount = TextEditingController(
    text: widget.suggestedKobo == null ? '' : (widget.suggestedKobo! / 100).ceil().toString(),
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  int _amountKobo() {
    final k = parseNairaToKobo(_amount.text);
    if (k == null || k < _minTopUpKobo) throw AppException('Enter at least ${formatNaira(_minTopUpKobo)}.');
    if (k > _maxTopUpKobo) throw AppException('The most you can add at once is ${formatNaira(_maxTopUpKobo)}.');
    return k;
  }

  Future<void> _payWithPaystack() async {
    final payment = await backend.startTopup(_amountKobo());
    await launchUrl(Uri.parse(payment.url), mode: LaunchMode.externalApplication);
    if (!mounted) return;
    // Back from Paystack: check the payment (the webhook usually got there first).
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _VerifyPaymentDialog(reference: payment.reference),
    );
    if (mounted) Navigator.pop(context, ok == true);
  }

  Future<void> _addTestMoney() async {
    await backend.testTopup(_amountKobo());
    if (!mounted) return;
    showSnack(context, 'Test money added');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return SheetBody(
      title: 'Add money',
      subtitle: 'Balance: ${formatNaira(widget.summary.availableKobo)}',
      children: [
        TextField(
          controller: _amount,
          autofocus: widget.suggestedKobo == null,
          keyboardType: TextInputType.number,
          style: AppText.h2,
          decoration: const InputDecoration(prefixText: '₦ ', hintText: '10,000'),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            for (final v in _quickAmountsNaira)
              ActionChip(label: Text(formatNaira(v * 100)), onPressed: () => setState(() => _amount.text = '$v')),
          ],
        ),
        const SizedBox(height: 20),
        if (!backend.isDemo) ...[
          BusyButton(label: 'Pay with card, transfer or USSD', icon: Icons.lock_rounded, onPressed: _payWithPaystack),
          const SizedBox(height: 6),
          Text(
            'Secured by Paystack. You\'ll come back here when you\'re done.',
            textAlign: TextAlign.center,
            style: AppText.small,
          ),
        ],
        if (widget.summary.allowTestTopups) ...[
          const SizedBox(height: AppSpace.md),
          _OutlinedBusyButton(label: 'Add test money', icon: Icons.science_outlined, onPressed: _addTestMoney),
          const SizedBox(height: 6),
          Text(
            'Test money isn\'t real. It\'s for trying escrow before Paystack is live.',
            textAlign: TextAlign.center,
            style: AppText.small,
          ),
        ],
      ],
    );
  }
}

/// Outlined twin of [BusyButton] for the secondary path.
class _OutlinedBusyButton extends StatefulWidget {
  const _OutlinedBusyButton({required this.label, required this.icon, required this.onPressed});

  final String label;
  final IconData icon;
  final Future<void> Function() onPressed;

  @override
  State<_OutlinedBusyButton> createState() => _OutlinedBusyButtonState();
}

class _OutlinedBusyButtonState extends State<_OutlinedBusyButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : _run,
      icon: _busy
          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(widget.icon),
      label: Text(widget.label),
    );
  }
}

/// Shown after returning from Paystack until the payment is confirmed.
class _VerifyPaymentDialog extends StatefulWidget {
  const _VerifyPaymentDialog({required this.reference});

  final String reference;

  @override
  State<_VerifyPaymentDialog> createState() => _VerifyPaymentDialogState();
}

class _VerifyPaymentDialogState extends State<_VerifyPaymentDialog> {
  String _status = 'pending';
  bool _checking = false;

  Future<void> _check() async {
    setState(() => _checking = true);
    try {
      final s = await backend.verifyTopup(widget.reference);
      if (!mounted) return;
      setState(() => _status = s);
      if (s == 'success') {
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (mounted) Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = switch (_status) {
      'success' => 'Payment received. Your wallet has been topped up.',
      'failed' => 'The payment didn\'t go through. Nothing was charged.',
      _ => 'Finished paying on Paystack? Tap below to update your balance.',
    };
    final pending = _status == 'pending';
    return AlertDialog(
      title: const Text('Checking your payment'),
      content: Text(text),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, _status == 'success'), child: Text(pending ? 'Close' : 'Done')),
        if (pending)
          TextButton(
            onPressed: _checking ? null : _check,
            child: _checking
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('I\'ve paid', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
      ],
    );
  }
}
