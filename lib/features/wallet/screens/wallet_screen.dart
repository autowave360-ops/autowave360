import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import '../widgets/balance_card.dart';
import '../widgets/escrow_explainer.dart';
import '../widgets/top_up_sheet.dart';
import '../widgets/transaction_row.dart';
import '../widgets/withdraw_sheet.dart';

/// Balance, escrow and activity. Drivers call it "Wallet", mechanics
/// "Earnings"; the content is the same, told from their side.
class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<WalletScreen> createState() => WalletScreenState();
}

/// Public so the tab shell can call [refresh] when the tab is opened.
class WalletScreenState extends State<WalletScreen> {
  WalletSummary? _summary;
  List<WalletTxn> _transactions = const [];
  Object? _error;

  bool get _isMechanic => widget.role == UserRole.mechanic;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    try {
      final results = await Future.wait<Object>([backend.walletSummary(), backend.transactions()]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as WalletSummary;
        _transactions = results[1] as List<WalletTxn>;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _addMoney(WalletSummary s) async {
    await showTopUpSheet(context, s);
    refresh();
  }

  Future<void> _withdraw(WalletSummary s) async {
    await showWithdrawSheet(context, s.availableKobo);
    refresh();
  }

  /// With a spendable balance: add money and withdraw. Without one (the payment provider holds
  /// each job's money): what's in escrow and paid out, and the mechanic's bank account.
  Widget _balanceCard(WalletSummary s) {
    if (!backend.holdsBalance) {
      return _isMechanic
          ? BalanceCard(
              title: 'Paid to your bank',
              availableKobo: s.paidOutKobo,
              heldKobo: s.incomingKobo,
              heldLabel: 'Secured for you in escrow',
              primaryLabel: 'Bank account',
              primaryIcon: Icons.account_balance_rounded,
              onPrimary: () => showPayoutAccountSheet(context),
              secondaryLabel: 'How it works',
              secondaryIcon: Icons.info_outline_rounded,
              onSecondary: _showEscrow,
            )
          : BalanceCard(
              title: 'Held in escrow for your jobs',
              availableKobo: s.inEscrowKobo,
              heldKobo: s.spentKobo,
              heldLabel: 'Paid to mechanics',
              primaryLabel: 'How escrow works',
              primaryIcon: Icons.info_outline_rounded,
              onPrimary: _showEscrow,
            );
    }
    return _isMechanic
        ? BalanceCard(
            availableKobo: s.availableKobo,
            heldKobo: s.incomingKobo,
            heldLabel: 'Secured for you in escrow',
            primaryLabel: 'Withdraw',
            primaryIcon: Icons.south_west_rounded,
            onPrimary: () => _withdraw(s),
            secondaryLabel: 'Add money',
            secondaryIcon: Icons.add_rounded,
            onSecondary: () => _addMoney(s),
          )
        : BalanceCard(
            availableKobo: s.availableKobo,
            heldKobo: s.inEscrowKobo,
            heldLabel: 'Held in escrow for jobs',
            primaryLabel: 'Add money',
            primaryIcon: Icons.add_rounded,
            onPrimary: () => _addMoney(s),
            secondaryLabel: 'Withdraw',
            secondaryIcon: Icons.south_west_rounded,
            onSecondary: () => _withdraw(s),
          );
  }

  void _showEscrow() {
    showAppSheet<void>(
      context,
      SheetBody(
        title: 'How escrow works',
        subtitle: _isMechanic ? 'Your money is safe from the moment the driver pays.' : 'Your money is safe until the job is done.',
        children: [EscrowExplainer(forMechanic: _isMechanic)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _summary;
    return TabPage(
      title: _isMechanic ? 'Earnings' : 'Wallet',
      onRefresh: refresh,
      children: [
        if (s == null && _error != null)
          EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Couldn\'t load your wallet',
            message: friendlyError(_error!),
            action: OutlinedButton(onPressed: refresh, child: const Text('Try again')),
          )
        else if (s == null)
          const LoadingBlock()
        else ...[
          const SizedBox(height: AppSpace.md),
          _balanceCard(s),
          const SizedBox(height: AppSpace.xl),
          _EscrowBanner(forMechanic: _isMechanic, onTap: _showEscrow),
          const SectionHeader('Activity'),
          if (_transactions.isEmpty)
            const ItemCard(icon: Icons.history_rounded, title: 'No activity yet', subtitle: 'Your payments will show up here.')
          else
            for (final t in _transactions) ...[
              TransactionRow(transaction: t),
              const SizedBox(height: AppSpace.sm + 2),
            ],
        ],
      ],
    );
  }
}

/// Dark banner under the balance: why the money is safe, and a way to learn
/// how escrow works.
class _EscrowBanner extends StatelessWidget {
  const _EscrowBanner({required this.forMechanic, required this.onTap});

  final bool forMechanic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(AppRadius.sheet - 4)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  forMechanic ? 'Paid for every job.\nSecured up front.' : 'Your money is safe\nuntil the job is done.',
                  style: AppText.h2.copyWith(color: Colors.white, fontSize: 21),
                ),
                const SizedBox(height: AppSpace.lg),
                PillCta(label: 'How it works', onTap: onTap),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.md),
          const Icon(Icons.shield_outlined, size: 84, color: Color(0x33FFFFFF)),
        ],
      ),
    );
  }
}
