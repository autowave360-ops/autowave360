import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import 'google_logo.dart';

/// White "Continue with Google" button. Google sign-in opens the browser and
/// comes back through the auth redirect, so there's no screen to push.
///
/// On a light page it gets a thin outline so it doesn't disappear.
class GoogleSignInButton extends StatefulWidget {
  const GoogleSignInButton({super.key, this.onDark = false});

  /// True when the button sits on a black background.
  final bool onDark;

  @override
  State<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<GoogleSignInButton> {
  bool _busy = false;

  Future<void> _signIn() async {
    setState(() => _busy = true);
    try {
      await backend.signInWithGoogle();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        side: widget.onDark ? null : const BorderSide(color: AppColors.line, width: 1.5),
      ),
      onPressed: _busy ? null : _signIn,
      child: _busy
          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
          : const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GoogleLogo(size: 20),
                SizedBox(width: 10),
                Text('Continue with Google'),
              ],
            ),
    );
  }
}
