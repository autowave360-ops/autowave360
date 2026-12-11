import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';

const _minWithdrawKobo = 10000; // ₦100

/// Withdraw to a bank account. Asks for the account first if none is saved.
Future<void> showWithdrawSheet(BuildContext context, int availableKobo) {
  return showAppSheet<void>(context, _WithdrawSheet(availableKobo: availableKobo));
}

/// Just the bank account, for when job payments are paid straight to it (no withdrawals).
/// The person's bank account. `forRecycling` words it for recycling payments (drivers).
Future<void> showPayoutAccountSheet(BuildContext context, {bool forRecycling = false}) {
  return showAppSheet<void>(
    context,
    _WithdrawSheet(availableKobo: 0, accountOnly: true, forRecycling: forRecycling),
  );
}

class _WithdrawSheet extends StatefulWidget {
  const _WithdrawSheet({required this.availableKobo, this.accountOnly = false, this.forRecycling = false});

  final int availableKobo;
  final bool accountOnly;
  final bool forRecycling;

  @override
  State<_WithdrawSheet> createState() => _WithdrawSheetState();
}

class _WithdrawSheetState extends State<_WithdrawSheet> {
  PayoutAccount? _account;
  bool _loading = true;
  bool _editing = false;
  List<Bank> _banks = const [];
  Bank? _bank;
  final _number = TextEditingController();
  final _amount = TextEditingController();
  String? _resolvedName;
  bool _resolving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _number.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      _account = await backend.payoutAccount();
    } catch (_) {
      // Treated as "no account yet".
    }
    if (!mounted) return;
    setState(() => _loading = false);
    if (_account == null) _startEditing();
  }

  Future<void> _startEditing() async {
    setState(() => _editing = true);
    if (_banks.isNotEmpty) return;
    try {
      final banks = await backend.banks();
      if (mounted) setState(() => _banks = banks);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  /// Looks up the account holder's name once bank and 10 digits are in.
  Future<void> _resolveName() async {
    final bank = _bank;
    if (bank == null || _number.text.length != 10) return;
    setState(() {
      _resolving = true;
      _resolvedName = null;
    });
    try {
      final name = await backend.resolveAccount(_number.text, bank.code);
      if (mounted) setState(() => _resolvedName = name);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _resolving = false);
    }
  }

  Future<void> _saveAccount() async {
    final bank = _bank;
    if (bank == null) throw const AppException('Choose your bank.');
    if (!RegExp(r'^\d{10}$').hasMatch(_number.text)) throw const AppException('Account numbers have 10 digits.');
    final account = PayoutAccount(
      bankName: bank.name,
      bankCode: bank.code,
      accountNumber: _number.text,
      accountName: _resolvedName,
    );
    await backend.savePayoutAccount(account);
    if (!mounted) return;
    if (widget.accountOnly) {
      showSnack(context, 'Bank account saved. Your job payments will be paid here.');
      Navigator.pop(context);
      return;
    }
    setState(() {
      _account = account;
      _editing = false;
    });
  }

  Future<void> _withdraw() async {
    final k = parseNairaToKobo(_amount.text);
    if (k == null || k < _minWithdrawKobo) throw AppException('The minimum withdrawal is ${formatNaira(_minWithdrawKobo)}.');
    if (k > widget.availableKobo) throw const AppException('That\'s more than your available balance.');
    final message = await backend.withdraw(k);
    if (!mounted) return;
    showSnack(context, message);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingBlock();
    if (_editing) return _accountForm();
    return widget.accountOnly ? _accountView() : _withdrawForm();
  }

  Widget _accountView() {
    return SheetBody(
      title: 'Your bank account',
      subtitle: widget.forRecycling
          ? 'Recycling payments are paid straight to this account.'
          : "When a driver releases a payment, it's paid straight to this account.",
      children: [_savedAccount(_account!)],
    );
  }

  Widget _savedAccount(PayoutAccount account) {
    return AppSurface(
      color: AppColors.canvas,
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.sm, AppSpace.sm, AppSpace.sm),
      child: Row(
        children: [
          const Icon(Icons.account_balance_rounded),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(account.accountName ?? account.bankName, style: AppText.title),
                Text('${account.bankName}, ${account.accountNumber}', style: AppText.small),
              ],
            ),
          ),
          TextButton(onPressed: _startEditing, child: const Text('Change')),
        ],
      ),
    );
  }

  Widget _accountForm() {
    return SheetBody(
      title: 'Your bank account',
      subtitle: widget.forRecycling
          ? 'Recycling payments are paid here. We check the name with your bank.'
          : widget.accountOnly
          ? 'Your job payments are paid here. We check the name with your bank.'
          : 'Withdrawals go here. We check the name with your bank.',
      children: [
        DropdownButtonFormField<Bank>(
          initialValue: _bank,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Bank'),
          items: [for (final b in _banks) DropdownMenuItem(value: b, child: Text(b.name))],
          onChanged: (b) {
            setState(() => _bank = b);
            _resolveName();
          },
        ),
        const SizedBox(height: AppSpace.md),
        TextField(
          controller: _number,
          keyboardType: TextInputType.number,
          maxLength: 10,
          decoration: const InputDecoration(labelText: 'Account number', counterText: ''),
          onChanged: (v) {
            if (v.length == 10) _resolveName();
          },
        ),
        const SizedBox(height: AppSpace.sm),
        if (_resolving) Text('Checking account…', style: AppText.small),
        if (_resolvedName != null)
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.go),
              const SizedBox(width: 6),
              Expanded(child: Text(_resolvedName!, style: AppText.title.copyWith(color: AppColors.go))),
            ],
          ),
        const SizedBox(height: AppSpace.lg),
        BusyButton(label: 'Save account', onPressed: _saveAccount),
      ],
    );
  }

  Widget _withdrawForm() {
    final account = _account!;
    return SheetBody(
      title: 'Withdraw to bank',
      children: [
        _savedAccount(account),
        const SizedBox(height: AppSpace.lg),
        TextField(
          controller: _amount,
          keyboardType: TextInputType.number,
          style: AppText.h2,
          decoration: InputDecoration(
            prefixText: '₦ ',
            hintText: '0',
            helperText: 'Available: ${formatNaira(widget.availableKobo)}',
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => setState(() => _amount.text = '${widget.availableKobo ~/ 100}'),
            child: const Text('Withdraw everything'),
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        BusyButton(label: 'Withdraw', onPressed: widget.availableKobo < _minWithdrawKobo ? null : _withdraw),
      ],
    );
  }
}
