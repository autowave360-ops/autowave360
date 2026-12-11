import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/countries.dart';

/// Phone number field with the country code button on the left.
class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.country,
    required this.onCountryChanged,
    required this.controller,
    this.autofocus = false,
  });

  final Country country;
  final ValueChanged<Country> onCountryChanged;
  final TextEditingController controller;
  final bool autofocus;

  Future<void> _chooseCountry(BuildContext context) async {
    final picked = await showModalBottomSheet<Country>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _CountrySheet(),
    );
    if (picked != null) onCountryChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
            side: const BorderSide(color: AppColors.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _chooseCountry(context),
            child: SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Text(country.flag, style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 6),
                    Text('+${country.dial}', style: AppText.title.copyWith(fontWeight: FontWeight.w700)),
                    const Icon(Icons.expand_more_rounded, size: 20, color: AppColors.muted),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Expanded(
          child: TextField(
            controller: controller,
            autofocus: autofocus,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: 0.5),
            decoration: InputDecoration(
              labelText: 'Phone number',
              hintText: country.code == 'NG' ? '0803 123 4567' : null,
            ),
          ),
        ),
      ],
    );
  }
}

/// Searchable country list.
class _CountrySheet extends StatefulWidget {
  const _CountrySheet();

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _query = '';

  bool _matches(Country c) {
    if (_query.isEmpty) return true;
    return c.name.toLowerCase().contains(_query.toLowerCase()) || c.dial.contains(_query.replaceAll('+', ''));
  }

  @override
  Widget build(BuildContext context) {
    final list = kCountries.where(_matches).toList();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.lg, 0, AppSpace.lg, AppSpace.sm),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: const InputDecoration(
                hintText: 'Search country or code',
                prefixIcon: Icon(Icons.search_rounded),
                fillColor: AppColors.canvas,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (_, i) {
                final c = list[i];
                return ListTile(
                  leading: Text(c.flag, style: const TextStyle(fontSize: 24)),
                  title: Text(c.name, style: AppText.title),
                  trailing: Text('+${c.dial}', style: AppText.small.copyWith(fontWeight: FontWeight.w600)),
                  onTap: () => Navigator.pop(context, c),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
