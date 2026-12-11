import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/geo.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';

/// Matches the limit in respond_to_request() on the server.
const kMaxQuoteKobo = 500000000; // ₦5,000,000
const _minQuoteKobo = 10000; // ₦100

typedef JobAcceptance = ({int quoteKobo, int etaMinutes});

/// Price and arrival time for a job. Resolves to null if dismissed.
Future<JobAcceptance?> showAcceptJobSheet(
  BuildContext context, {
  required ServiceRequest job,
  int? minPriceKobo,
  double? distanceKm,
}) {
  return showAppSheet<JobAcceptance>(
    context,
    _AcceptJobSheet(job: job, minPriceKobo: minPriceKobo, distanceKm: distanceKm),
  );
}

class _AcceptJobSheet extends StatefulWidget {
  const _AcceptJobSheet({required this.job, this.minPriceKobo, this.distanceKm});

  final ServiceRequest job;
  final int? minPriceKobo;
  final double? distanceKm;

  @override
  State<_AcceptJobSheet> createState() => _AcceptJobSheetState();
}

class _AcceptJobSheetState extends State<_AcceptJobSheet> {
  late final TextEditingController _price;
  late int _etaMinutes;

  @override
  void initState() {
    super.initState();
    // Suggest the driver's budget, else the workshop's starting price.
    final suggested = ((widget.job.budgetKobo ?? widget.minPriceKobo ?? 0) ~/ 100).toString();
    _price = TextEditingController(text: suggested)
      // Pre-selected so typing replaces the suggestion instead of appending to it.
      ..selection = TextSelection(baseOffset: 0, extentOffset: suggested.length);
    // Rough drive time, rounded up to 5 minutes.
    final km = widget.distanceKm;
    _etaMinutes = km == null ? 20 : ((roughEtaSeconds(km) / 60 / 5).ceil() * 5).clamp(5, 90);
  }

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  void _selectAllPrice() => _price.selection = TextSelection(baseOffset: 0, extentOffset: _price.text.length);

  void _submit() {
    final k = parseNairaToKobo(_price.text);
    if (k == null || k < _minQuoteKobo) {
      showSnack(context, 'Enter your price (at least ${formatNaira(_minQuoteKobo)}).');
      return;
    }
    if (k > kMaxQuoteKobo) {
      showSnack(context, 'That price looks too high. The most you can quote is ${formatNaira(kMaxQuoteKobo)}.');
      return;
    }
    Navigator.pop(context, (quoteKobo: k, etaMinutes: _etaMinutes));
  }

  @override
  Widget build(BuildContext context) {
    final etaChoices = {5, 10, 15, 20, 30, 45, 60, _etaMinutes}.toList()..sort();
    final budget = widget.job.budgetKobo;
    return SheetBody(
      title: 'Accept this job',
      subtitle: 'The driver pays this into escrow. You get it when they confirm the job is done.',
      children: [
        TextField(
          controller: _price,
          autofocus: true,
          keyboardType: TextInputType.number,
          onTap: _selectAllPrice,
          style: AppText.h2,
          decoration: InputDecoration(
            labelText: 'Your price',
            prefixText: '₦ ',
            helperText: budget == null ? null : 'Driver\'s budget: ${formatNaira(budget)}',
          ),
        ),
        const SectionHeader('How soon can you get there?', padding: EdgeInsets.only(top: 20, bottom: 10)),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            for (final m in etaChoices)
              ChoiceChip(label: Text('$m min'), selected: _etaMinutes == m, onSelected: (_) => setState(() => _etaMinutes = m)),
          ],
        ),
        const SizedBox(height: AppSpace.xl),
        ElevatedButton(onPressed: _submit, child: const Text('Accept and send price')),
      ],
    );
  }
}
