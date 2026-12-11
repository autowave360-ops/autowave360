import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../widgets/password_field.dart';

/// Shown after someone opens the reset link from their email: choose a new
/// password. The link has already signed them in, so "Continue" goes
/// straight into the app.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _done = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_password.text.length < 8) throw const AppException('Your new password needs at least 8 characters.');
    if (_password.text != _confirm.text) throw const AppException('The two passwords don\'t match.');
    await backend.setCredentials(password: _password.text);
    if (mounted) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _done ? _success() : _form(),
      ),
    );
  }

  Widget _form() {
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.xxl + AppSpace.lg, AppSpace.xl, AppSpace.xl),
      children: [
        Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
          child: const Icon(Icons.lock_reset_rounded, color: Colors.white, size: 30),
        ),
        const SizedBox(height: AppSpace.xl),
        Text('Set a new password', style: AppText.h1.copyWith(fontSize: 32)),
        const SizedBox(height: 10),
        Text('Choose something you\'ll remember and nobody could guess.', style: AppText.body.copyWith(color: AppColors.muted, fontSize: 16)),
        const SizedBox(height: 28),
        PasswordField(controller: _password, label: 'New password', newPassword: true, textInputAction: TextInputAction.next),
        const SizedBox(height: AppSpace.md),
        PasswordStrength(controller: _password),
        const SizedBox(height: AppSpace.lg),
        PasswordField(controller: _confirm, label: 'Confirm new password', newPassword: true, textInputAction: TextInputAction.done),
        const SizedBox(height: AppSpace.xl),
        BusyButton(label: 'Update password', onPressed: _save),
        const SizedBox(height: AppSpace.sm),
        Center(child: TextButton(onPressed: widget.onDone, child: const Text('Not now'))),
      ],
    );
  }

  Widget _success() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.lg, AppSpace.xl, AppSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, size: 48, color: Colors.white),
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          Text('Password updated', textAlign: TextAlign.center, style: AppText.h1.copyWith(fontSize: 30)),
          const SizedBox(height: AppSpace.md),
          Text(
            'You\'re all set. Use your new password next time you log in.',
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: AppColors.muted, fontSize: 16),
          ),
          const Spacer(),
          ElevatedButton(onPressed: widget.onDone, child: const Text('Continue')),
        ],
      ),
    );
  }
}
