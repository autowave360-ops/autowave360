import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/backend.dart';
import 'login_screen.dart';

/// "We sent you an email" after asking to reset a password.
class CheckEmailScreen extends StatelessWidget {
  const CheckEmailScreen({super.key, required this.email});

  final String email;

  void _toLogin(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (r) => r.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.lg, AppSpace.xl, AppSpace.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
                  child: const Icon(Icons.mark_email_read_outlined, size: 44, color: AppColors.ink),
                ),
              ),
              const SizedBox(height: AppSpace.xl),
              Text('Check your email', textAlign: TextAlign.center, style: AppText.h1.copyWith(fontSize: 30)),
              const SizedBox(height: AppSpace.md),
              Text(
                'If $email has an AutoWave account, we\'ve sent a link to reset the password. Open it on this phone.',
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: AppColors.muted, fontSize: 16),
              ),
              const Spacer(),
              if (backend.isDemo) ...[
                OutlinedButton(
                  onPressed: backend.simulatePasswordRecovery,
                  child: const Text('Demo: open the reset link'),
                ),
                const SizedBox(height: AppSpace.md),
              ],
              ElevatedButton(onPressed: () => _toLogin(context), child: const Text('Back to log in')),
              const SizedBox(height: AppSpace.sm),
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Use a different email')),
            ],
          ),
        ),
      ),
    );
  }
}
