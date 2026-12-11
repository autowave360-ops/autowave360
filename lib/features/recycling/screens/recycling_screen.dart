import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_map.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import '../../wallet/widgets/withdraw_sheet.dart';
import '../widgets/impact_summary.dart';
import '../widgets/recycling_rows.dart';
import 'new_recycling_screen.dart';

/// Recycle car parts for money: impact so far, what can be recycled, the
/// driver's requests, and drop-off centres.
class RecyclingScreen extends StatefulWidget {
  const RecyclingScreen({super.key});

  @override
  State<RecyclingScreen> createState() => _RecyclingScreenState();
}

class _RecyclingScreenState extends State<RecyclingScreen> {
  List<RecyclingRate>? _rates;
  List<RecyclingCentre> _centres = const [];
  List<RecyclingRequest> _requests = const [];
  RecyclingImpact _impact = const RecyclingImpact(co2Kg: 0, paidKobo: 0, items: 0);
  Object? _error;

  /// The payment provider pays recycling straight to a bank account, so ask for one up front.
  bool _needsBankAccount = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait<Object>([
        backend.recyclingRates(),
        backend.recyclingCentres(),
        backend.myRecycling(),
        backend.recyclingImpact(),
      ]);
      if (!mounted) return;
      setState(() {
        _rates = r[0] as List<RecyclingRate>;
        _centres = r[1] as List<RecyclingCentre>;
        _requests = r[2] as List<RecyclingRequest>;
        _impact = r[3] as RecyclingImpact;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
    _checkBankAccount();
  }

  Future<void> _checkBankAccount() async {
    if (backend.holdsBalance) return; // paid into the in-app wallet instead
    try {
      final account = await backend.payoutAccount();
      if (mounted) setState(() => _needsBankAccount = account == null);
    } catch (_) {
      // Not critical here: staff can't pay without one and will ask.
    }
  }

  Future<void> _addBankAccount() async {
    await showPayoutAccountSheet(context, forRecycling: true);
    _checkBankAccount();
  }

  Future<void> _start(RecyclingRate rate) async {
    final done = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NewRecyclingScreen(rates: _rates!, centres: _centres, initial: rate)),
    );
    if (done == true) _load();
  }

  Future<void> _cancel(RecyclingRequest r) async {
    try {
      await backend.cancelRecycling(r.id);
      _load();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  LatLng get _centresMidpoint => LatLng(
        _centres.map((c) => c.lat).reduce((a, b) => a + b) / _centres.length,
        _centres.map((c) => c.lng).reduce((a, b) => a + b) / _centres.length,
      );

  @override
  Widget build(BuildContext context) {
    final rates = _rates;
    return TabPage(
      title: 'Recycle',
      subtitle: 'Get paid for old parts and keep them out of the gutter.',
      onRefresh: _load,
      children: [
        if (rates == null && _error != null)
          EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Couldn\'t load recycling',
            message: friendlyError(_error!),
            action: OutlinedButton(onPressed: _load, child: const Text('Try again')),
          )
        else if (rates == null)
          const LoadingBlock()
        else ...[
          const SizedBox(height: AppSpace.md),
          ImpactSummary(impact: _impact),
          if (_needsBankAccount) ...[
            const SizedBox(height: AppSpace.md),
            Callout(
              icon: Icons.account_balance_rounded,
              title: 'Add your bank account',
              message: 'We pay for your recycled parts straight to your bank account.',
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(onPressed: _addBankAccount, child: const Text('Add bank account')),
              ),
            ),
          ],
          SectionHeader(
            'What do you want to recycle?',
            subtitle: backend.holdsBalance
                ? 'Indicative prices. The final amount is confirmed at collection and paid into your wallet.'
                : 'Indicative prices. The final amount is confirmed at collection and paid to your bank account.',
          ),
          GroupedList(
            dividerIndent: 70,
            children: [for (final r in rates) RecyclingRateRow(rate: r, onTap: () => _start(r))],
          ),
          if (_requests.isNotEmpty) ...[
            const SectionHeader('Your requests'),
            GroupedList(
              dividerIndent: 70,
              children: [
                for (final m in _requests)
                  RecyclingRequestRow(
                    request: m,
                    rate: rates.where((x) => x.itemType == m.itemType).firstOrNull,
                    onCancel: () => _cancel(m),
                  ),
              ],
            ),
          ],
          if (_centres.isNotEmpty) ...[
            const SectionHeader('Drop-off centres'),
            AppSurface(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SizedBox(
                    height: 170,
                    child: AppMap(
                      center: _centresMidpoint,
                      zoom: 10.6,
                      interactive: false,
                      pins: [for (final c in _centres) MapPin(LatLng(c.lat, c.lng), PinKind.centre)],
                    ),
                  ),
                  for (var i = 0; i < _centres.length; i++) ...[
                    if (i > 0) const Divider(indent: 70),
                    RecyclingCentreRow(centre: _centres[i]),
                  ],
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}
