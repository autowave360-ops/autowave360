import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../widgets/auth_form_page.dart';
import '../widgets/google_sign_in_button.dart';
import '../widgets/password_field.dart';
import 'forgot_password_screen.dart';
import 'phone_sign_in_screen.dart';
import 'sign_up_screen.dart';

final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Log in with email and password, or jump to Google or phone.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    if (!emailPattern.hasMatch(email)) throw const AppException('Enter a valid email address.');
    if (_password.text.isEmpty) throw const AppException('Enter your password.');
    await backend.signInWithEmail(email, _password.text);
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  void _forgot() => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => ForgotPasswordScreen(email: _email.text.trim())),
      );

  void _phone() => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const PhoneSignInScreen()));

  void _signUp() => Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => const SignUpScreen()));

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: AuthFormPage(
        title: 'Welcome back',
        message: 'Log in to find help, track your mechanic and manage your payments.',
        children: [
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'Email address'),
          ),
          const SizedBox(height: AppSpace.md),
          PasswordField(controller: _password, textInputAction: TextInputAction.done),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: _forgot, child: const Text('Forgot password?')),
          ),
          const SizedBox(height: AppSpace.sm),
          BusyButton(label: 'Log in', onPressed: _submit),
          const SizedBox(height: AppSpace.xl),
          const OrDivider(text: 'or continue with'),
          const SizedBox(height: AppSpace.xl),
          const GoogleSignInButton(),
          const SizedBox(height: AppSpace.md),
          OutlinedButton.icon(
            onPressed: _phone,
            icon: const Icon(Icons.phone_iphone_rounded),
            label: const Text('Continue with phone'),
          ),
          const SizedBox(height: AppSpace.xl),
          Center(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('New to AutoWave?', style: AppText.body.copyWith(color: AppColors.muted)),
                TextButton(onPressed: _signUp, child: const Text('Create account')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
