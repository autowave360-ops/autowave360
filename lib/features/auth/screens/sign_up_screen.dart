import 'package:flutter/material.dart';

import '../../../core/config/env.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../data/countries.dart';
import '../widgets/auth_form_page.dart';
import '../widgets/google_sign_in_button.dart';
import '../widgets/phone_field.dart';
import 'email_entry_screen.dart';
import 'login_screen.dart';
import 'verify_code_screen.dart';

/// Sign up starts with a mobile number and a code texted to it. Google and
/// email are the other ways in. After verifying, the app asks for the rest
/// (name, password) and then a few questions.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  Country _country = countryByCode(Env.defaultCountry);
  final _phone = TextEditingController();
  bool _agreed = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (!_country.looksValid(_phone.text)) throw const AppException('Check the phone number.');
    if (!_agreed) throw const AppException('Tick the box to agree, then continue.');
    final e164 = _country.toE164(_phone.text);
    await backend.sendPhoneCode(e164);
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => VerifyCodeScreen.phone(phone: e164)));
  }

  void _email() => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const EmailEntryScreen()));

  void _logIn() => Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => const LoginScreen()));

  @override
  Widget build(BuildContext context) {
    return AuthFormPage(
      title: 'Sign up',
      message: 'Enter your mobile number',
      children: [
        PhoneField(
          country: _country,
          onCountryChanged: (c) => setState(() => _country = c),
          controller: _phone,
        ),
        const SizedBox(height: AppSpace.lg),
        BusyButton(label: 'Continue', onPressed: _continue),
        const SizedBox(height: AppSpace.lg),
        InkWell(
          borderRadius: BorderRadius.circular(AppRadius.control),
          onTap: () => setState(() => _agreed = !_agreed),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(value: _agreed, onChanged: (v) => setState(() => _agreed = v ?? false)),
                const SizedBox(width: AppSpace.xs),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'By continuing you agree to calls, including autodialer, WhatsApp, or text from AutoWave.',
                      style: AppText.small.copyWith(color: AppColors.body, height: 1.4),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        const OrDivider(),
        const SizedBox(height: AppSpace.lg),
        const GoogleSignInButton(),
        const SizedBox(height: AppSpace.md),
        OutlinedButton.icon(
          onPressed: _email,
          icon: const Icon(Icons.mail_outline_rounded),
          label: const Text('Continue with Email'),
        ),
        const SizedBox(height: AppSpace.xl),
        Center(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Already have an account?', style: AppText.body.copyWith(color: AppColors.muted)),
              TextButton(onPressed: _logIn, child: const Text('Log in')),
            ],
          ),
        ),
      ],
    );
  }
}
