import 'package:flutter/material.dart';

import '../../../core/config/env.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../data/countries.dart';
import '../widgets/auth_form_page.dart';
import '../widgets/phone_field.dart';
import 'verify_code_screen.dart';

/// Step 1 of phone sign-in: number with country picker.
class PhoneSignInScreen extends StatefulWidget {
  const PhoneSignInScreen({super.key});

  @override
  State<PhoneSignInScreen> createState() => _PhoneSignInScreenState();
}

class _PhoneSignInScreenState extends State<PhoneSignInScreen> {
  Country _country = countryByCode(Env.defaultCountry);
  final _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (!_country.looksValid(_phone.text)) throw const AppException('Check the phone number.');
    final e164 = _country.toE164(_phone.text);
    await backend.sendPhoneCode(e164);
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => VerifyCodeScreen.phone(phone: e164)));
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormPage(
      title: 'Your phone number',
      message: 'We\'ll text you a 6-digit code. Drivers and mechanics use this number to reach each other on a job.',
      children: [
        PhoneField(
          country: _country,
          onCountryChanged: (c) => setState(() => _country = c),
          controller: _phone,
          autofocus: true,
        ),
        const SizedBox(height: 24),
        BusyButton(label: 'Send code', onPressed: _sendCode),
      ],
    );
  }
}
