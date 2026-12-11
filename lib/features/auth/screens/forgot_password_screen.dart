import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../widgets/auth_form_page.dart';
import 'check_email_screen.dart';
import 'login_screen.dart';

/// Ask for the email, then send the reset link.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.email = ''});

  /// Carried over from the log in screen, so it isn't typed twice.
  final String email;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.email);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (!emailPattern.hasMatch(email)) throw const AppException('Enter the email you signed up with.');
    await backend.resetPassword(email);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => CheckEmailScreen(email: email)));
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormPage(
      title: 'Forgot password?',
      message: 'No problem. Enter your email and we\'ll send you a link to choose a new one.',
      children: [
        TextField(
          controller: _email,
          autofocus: widget.email.isEmpty,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(labelText: 'Email address'),
        ),
        const SizedBox(height: AppSpace.xl),
        BusyButton(label: 'Send reset link', onPressed: _send),
        const SizedBox(height: AppSpace.sm),
        Center(child: TextButton(onPressed: () => Navigator.pop(context), child: const Text('Back to log in'))),
      ],
    );
  }
}
