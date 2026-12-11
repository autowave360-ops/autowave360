import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Password box with an eye button to show what you typed.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.label = 'Password',
    this.helper,
    this.newPassword = false,
    this.textInputAction,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? helper;

  /// A password being created (not typed to log in), for the keyboard's
  /// autofill and "suggest a strong password".
  final bool newPassword;
  final TextInputAction? textInputAction;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: !_visible,
      enableSuggestions: false,
      autocorrect: false,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
      autofillHints: [widget.newPassword ? AutofillHints.newPassword : AutofillHints.password],
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helper,
        suffixIcon: IconButton(
          tooltip: _visible ? 'Hide password' : 'Show password',
          onPressed: () => setState(() => _visible = !_visible),
          icon: Icon(_visible ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.muted),
        ),
      ),
    );
  }
}

/// Four bars and a word that say how strong the password being typed is.
class PasswordStrength extends StatelessWidget {
  const PasswordStrength({super.key, required this.controller});

  final TextEditingController controller;

  static int score(String p) {
    if (p.isEmpty) return 0;
    var s = 0;
    if (p.length >= 8) s++;
    if (p.length >= 12) s++;
    if (RegExp(r'[a-z]').hasMatch(p) && RegExp(r'[A-Z]').hasMatch(p)) s++;
    if (RegExp(r'\d').hasMatch(p)) s++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p)) s++;
    // Too short is always weak, however it's mixed.
    return p.length < 8 ? s.clamp(0, 1) : s;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final s = score(value.text);
        final filled = s.clamp(0, 4);
        final label = value.text.isEmpty ? 'Use at least 8 characters' : (s <= 2 ? 'Weak' : (s == 3 ? 'Okay' : 'Strong'));
        return Row(
          children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(right: i == 3 ? 0 : 5),
                  decoration: BoxDecoration(
                    color: i < filled ? AppColors.ink : AppColors.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            const SizedBox(width: AppSpace.md),
            Text(label, style: AppText.small.copyWith(fontWeight: FontWeight.w600)),
          ],
        );
      },
    );
  }
}
