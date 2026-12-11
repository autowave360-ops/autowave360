import 'package:flutter/material.dart';

import '../../../core/config/env.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../../../data/models/models.dart';
import '../../auth/data/countries.dart';
import '../../auth/widgets/phone_field.dart';

/// Edit name and phone. Pops with true when saved.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.profile});

  final Profile profile;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final _name = TextEditingController(text: widget.profile.fullName ?? '');
  late Country _country = countryByCode(widget.profile.countryCode ?? Env.defaultCountry);
  late final _phone = TextEditingController(text: _nationalNumber(widget.profile.phone));

  /// "+2348031234567" → "08031234567" for the selected country.
  String _nationalNumber(String? e164) {
    if (e164 == null) return '';
    final digits = e164.replaceAll(RegExp(r'\D'), '');
    return digits.startsWith(_country.dial) ? '0${digits.substring(_country.dial.length)}' : digits;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().length < 2) throw const AppException('Enter your name.');
    if (!_country.looksValid(_phone.text)) throw const AppException('Check the phone number.');
    await backend.updateProfile(fullName: _name.text.trim(), phone: _country.toE164(_phone.text), countryCode: _country.code);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Name and phone')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.page),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Full name'),
          ),
          const SizedBox(height: AppSpace.md),
          PhoneField(country: _country, onCountryChanged: (c) => setState(() => _country = c), controller: _phone),
          const SizedBox(height: AppSpace.xl),
          BusyButton(label: 'Save changes', onPressed: _save),
        ],
      ),
    );
  }
}
