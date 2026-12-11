import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../widgets/auth_form_page.dart';
import 'login_screen.dart';
import 'verify_code_screen.dart';

/// Sign up or sign in with an email address: type it, get a code by email.
class EmailEntryScreen extends StatefulWidget {
  const EmailEntryScreen({super.key});

  @override
  State<EmailEntryScreen> createState() => _EmailEntryScreenState();
}

class _EmailEntryScreenState extends State<EmailEntryScreen> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final email = _email.text.trim();
    if (!emailPattern.hasMatch(email)) throw const AppException('Enter a valid email address.');
    await backend.sendEmailCode(email);
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => VerifyCodeScreen.email(email: email)));
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormPage(
      title: 'Your email',
      message: 'Enter your email address and we\'ll send you a code.',
      children: [
        TextField(
          controller: _email,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(labelText: 'Email address'),
        ),
        const SizedBox(height: AppSpace.xl),
        BusyButton(label: 'Continue', onPressed: _continue),
      ],
    );
  }
}
