import 'package:flutter/material.dart';

import '../../../app/session.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import '../../places/place_picker_screen.dart';

/// A mechanic's workshop details. Shown once at sign-up ([firstTime]) and
/// again from Profile to edit them.
class WorkshopSetupScreen extends StatefulWidget {
  const WorkshopSetupScreen({super.key, this.firstTime = false, this.existing});

  final bool firstTime;
  final WorkshopProfile? existing;

  @override
  State<WorkshopSetupScreen> createState() => _WorkshopSetupScreenState();
}

class _WorkshopSetupScreenState extends State<WorkshopSetupScreen> {
  late final TextEditingController _business;
  late final TextEditingController _bio;
  late final TextEditingController _price;
  late final TextEditingController _years;
  late final Set<String> _services;
  late double _radiusKm;
  Place? _place;

  @override
  void initState() {
    super.initState();
    final w = widget.existing;
    _business = TextEditingController(text: w?.businessName ?? '');
    _bio = TextEditingController(text: w?.bio ?? '');
    _price = TextEditingController(text: w == null ? '' : (w.minPriceKobo ~/ 100).toString());
    _years = TextEditingController(text: w == null ? '' : w.yearsExperience.toString());
    _services = {...?w?.services};
    _radiusKm = (w?.serviceRadiusKm ?? 15).toDouble();
    if (w != null) _place = Place(address: w.baseAddress, title: w.baseAddress, lat: w.baseLat, lng: w.baseLng);
  }

  @override
  void dispose() {
    _business.dispose();
    _bio.dispose();
    _price.dispose();
    _years.dispose();
    super.dispose();
  }

  Future<void> _pickLocation() async {
    final p = await pickPlace(context, title: 'Workshop location', hint: 'Where are you based?');
    if (p != null) setState(() => _place = p);
  }

  Future<void> _save() async {
    if (_business.text.trim().length < 2) throw const AppException('Add your business name.');
    if (_services.isEmpty) throw const AppException('Pick at least one service you offer.');
    final price = parseNairaToKobo(_price.text);
    if (price == null || price < 10000) throw const AppException('Set your starting price (at least ₦100).');
    final place = _place;
    if (place == null) throw const AppException('Add your workshop location.');

    await backend.saveWorkshop(
      WorkshopProfile(
        businessName: _business.text.trim(),
        bio: _bio.text.trim(),
        services: _services.toList(),
        minPriceKobo: price,
        baseAddress: place.address,
        baseLat: place.lat,
        baseLng: place.lng,
        serviceRadiusKm: _radiusKm.round(),
        yearsExperience: int.tryParse(_years.text.trim()) ?? 0,
      ),
    );
    if (!mounted) return;
    if (widget.firstTime) {
      refreshSession();
    } else {
      showSnack(context, 'Workshop saved');
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: widget.firstTime ? null : const Text('Workshop details'),
        actions: [if (widget.firstTime) TextButton(onPressed: backend.signOut, child: const Text('Sign out'))],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpace.xl, 0, AppSpace.xl, AppSpace.xxl),
          children: [
            if (widget.firstTime) ...[
              const Text('Set up your workshop', style: AppText.h1),
              const SizedBox(height: AppSpace.sm),
              Text(
                'Drivers see this when they search. Clear details get more requests.',
                style: AppText.body.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: AppSpace.xl),
            ],
            TextField(
              controller: _business,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Business name', hintText: 'e.g. Tunde Auto Works'),
            ),
            const SectionHeader('Services you offer'),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [
                for (final s in kServiceTypes)
                  FilterChip(
                    label: Text(s),
                    selected: _services.contains(s),
                    onSelected: (on) => setState(() => on ? _services.add(s) : _services.remove(s)),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.xl),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Starting price', prefixText: '₦ ', helperText: 'Lowest you charge'),
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: TextField(
                    controller: _years,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Years working', helperText: ' '),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.lg),
            PickerField(
              icon: Icons.storefront_rounded,
              label: 'Workshop location',
              value: _place?.address,
              placeholder: 'Search for your address',
              onTap: _pickLocation,
            ),
            SectionHeader('I\'ll travel up to ${_radiusKm.round()} km'),
            Slider(
              value: _radiusKm,
              min: 2,
              max: 50,
              divisions: 48,
              label: '${_radiusKm.round()} km',
              onChanged: (v) => setState(() => _radiusKm = v),
            ),
            const SizedBox(height: AppSpace.lg),
            TextField(
              controller: _bio,
              maxLines: 3,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'About your workshop (optional)',
                hintText: 'What you\'re best at, brands you know, hours',
              ),
            ),
            const SizedBox(height: AppSpace.md),
            BusyButton(label: widget.firstTime ? 'Start getting jobs' : 'Save changes', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
