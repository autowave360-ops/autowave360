import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import '../../places/place_picker_screen.dart';

enum _Method { pickup, dropoff }

const _conditions = ['Not working', 'Damaged or leaking', 'Still works'];

/// Book a pickup or a drop-off for one item type. The estimate at the bottom
/// updates as the driver changes the quantity.
class NewRecyclingScreen extends StatefulWidget {
  const NewRecyclingScreen({super.key, required this.rates, required this.centres, required this.initial});

  final List<RecyclingRate> rates;
  final List<RecyclingCentre> centres;
  final RecyclingRate initial;

  @override
  State<NewRecyclingScreen> createState() => _NewRecyclingScreenState();
}

class _NewRecyclingScreenState extends State<NewRecyclingScreen> {
  late RecyclingRate _rate = widget.initial;
  late double _quantity = _defaultQuantity(widget.initial);
  String _condition = _conditions.first;
  _Method _method = _Method.pickup;
  Place? _pickup;
  RecyclingCentre? _centre;
  DateTime? _date;
  final _notes = TextEditingController();

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  static double _defaultQuantity(RecyclingRate r) => r.unit == 'kg' ? 10 : 1;

  /// Weight goes up in 5 kg steps; items and litres one at a time.
  double get _step => _rate.unit == 'kg' ? 5 : 1;

  List<RecyclingCentre> get _eligibleCentres =>
      widget.centres.where((c) => c.accepts.isEmpty || c.accepts.contains(_rate.itemType)).toList();

  void _changeRate(RecyclingRate r) {
    setState(() {
      _rate = r;
      _quantity = _defaultQuantity(r);
      if (_centre != null && !_eligibleCentres.contains(_centre)) _centre = null;
    });
  }

  Future<void> _pickAddress() async {
    final p = await pickPlace(context, title: 'Pickup address');
    if (p != null) setState(() => _pickup = p);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
      initialDate: _date ?? now.add(const Duration(days: 1)),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _submit() async {
    final pickup = _method == _Method.pickup;
    if (pickup && _pickup == null) throw const AppException('Add the pickup address.');
    if (!pickup && _centre == null) throw const AppException('Choose a drop-off centre.');
    await backend.submitRecycling(
      itemType: _rate.itemType,
      quantity: _quantity,
      condition: _condition,
      notes: _notes.text.trim(),
      method: pickup ? 'pickup' : 'dropoff',
      centreId: _centre?.id,
      pickup: _pickup,
      preferredDate: _date,
    );
    if (!mounted) return;
    showSnack(context, pickup ? 'Pickup requested. We\'ll confirm a time.' : 'Drop-off booked. Show this request at the centre.');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final pickup = _method == _Method.pickup;
    final showHazardWarning = _rate.isHazardous && _condition == 'Damaged or leaking';

    return Scaffold(
      appBar: AppBar(title: const Text('Recycle')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpace.page, 0, AppSpace.page, AppSpace.xl),
        children: [
          DropdownButtonFormField<RecyclingRate>(
            initialValue: _rate,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Item'),
            items: [for (final r in widget.rates) DropdownMenuItem(value: r, child: Text(r.label))],
            onChanged: (r) {
              if (r != null) _changeRate(r);
            },
          ),
          SectionHeader('How many ${_rate.unitLabel}?'),
          _QuantityStepper(
            label: '${formatQuantity(_quantity)} ${_rate.unitFor(_quantity)}',
            onDecrease: _quantity <= _step ? null : () => setState(() => _quantity = _quantity - _step),
            onIncrease: () => setState(() => _quantity += _step),
          ),
          if (_rate.unit != 'unit')
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Your best guess is fine. We weigh it at collection.',
                textAlign: TextAlign.center,
                style: AppText.small,
              ),
            ),
          const SectionHeader('Condition'),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              for (final c in _conditions)
                ChoiceChip(label: Text(c), selected: _condition == c, onSelected: (_) => setState(() => _condition = c)),
            ],
          ),
          if (showHazardWarning) ...[
            const SizedBox(height: AppSpace.md),
            const Callout(
              tone: Tone.danger,
              icon: Icons.warning_amber_rounded,
              message: 'Don\'t touch or move a leaking battery or oil yourself. '
                  'Keep it outside, away from children and fire. Our team will handle it.',
            ),
          ],
          const SectionHeader('How should it reach us?'),
          SegmentedButton<_Method>(
            segments: const [
              ButtonSegment(value: _Method.pickup, label: Text('We pick it up'), icon: Icon(Icons.local_shipping_outlined)),
              ButtonSegment(value: _Method.dropoff, label: Text('I\'ll drop it off'), icon: Icon(Icons.storefront_outlined)),
            ],
            selected: {_method},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _method = s.first),
          ),
          const SizedBox(height: AppSpace.md),
          if (pickup)
            PickerField(
              icon: Icons.place_rounded,
              label: 'Pickup address',
              value: _pickup?.address,
              placeholder: 'Add pickup address',
              onTap: _pickAddress,
            )
          else if (_eligibleCentres.isEmpty)
            const Callout(tone: Tone.danger, message: 'No centre accepts this item yet. Choose pickup instead.')
          else
            AppSurface(
              padding: EdgeInsets.zero,
              child: RadioGroup<RecyclingCentre>(
                groupValue: _centre,
                onChanged: (v) => setState(() => _centre = v),
                child: Column(
                  children: [
                    for (final c in _eligibleCentres)
                      RadioListTile<RecyclingCentre>(
                        value: c,
                        activeColor: AppColors.ink,
                        title: Text(c.name, style: AppText.title),
                        subtitle: Text(c.hours == null ? c.address : '${c.address}\n${c.hours}'),
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpace.md),
          PickerField(
            icon: Icons.event_rounded,
            label: 'Preferred date',
            value: _date == null ? null : formatDate(_date!),
            placeholder: 'Any day (optional)',
            onTap: _pickDate,
          ),
          const SizedBox(height: AppSpace.md),
          TextField(
            controller: _notes,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Notes for the collector (optional)'),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KeyValueRow('Estimated payment', formatNaira((_rate.rateKobo * _quantity).round()), strong: true, valueColor: AppColors.go),
            KeyValueRow('CO₂ kept out of the air', 'about ${formatQuantity(_rate.co2Kg * _quantity)} kg'),
            const SizedBox(height: AppSpace.sm),
            BusyButton(label: pickup ? 'Request pickup' : 'Book drop-off', kind: ButtonKind.success, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({required this.label, required this.onDecrease, required this.onIncrease});

  final String label;
  final VoidCallback? onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    final style = IconButton.styleFrom(
      backgroundColor: AppColors.canvas,
      foregroundColor: AppColors.ink,
      disabledBackgroundColor: AppColors.canvas,
      disabledForegroundColor: AppColors.disabled,
    );
    return AppSurface(
      padding: const EdgeInsets.all(AppSpace.sm),
      child: Row(
        children: [
          IconButton.filled(style: style, tooltip: 'Less', onPressed: onDecrease, icon: const Icon(Icons.remove_rounded)),
          Expanded(child: Text(label, textAlign: TextAlign.center, style: AppText.h2)),
          IconButton.filled(style: style, tooltip: 'More', onPressed: onIncrease, icon: const Icon(Icons.add_rounded)),
        ],
      ),
    );
  }
}
