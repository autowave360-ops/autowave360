import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/backend.dart';
import '../widgets/auth_form_page.dart';
import '../widgets/code_field.dart';

/// The 6-digit code that was texted to a phone or emailed. Verifies as soon
/// as six digits are in, so most people never tap the button.
class VerifyCodeScreen extends StatefulWidget {
  const VerifyCodeScreen.phone({super.key, required String phone})
      : target = phone,
        isEmail = false;

  const VerifyCodeScreen.email({super.key, required String email})
      : target = email,
        isEmail = true;

  /// The phone number (+234...) or email address the code went to.
  final String target;
  final bool isEmail;

  @override
  State<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends State<VerifyCodeScreen> {
  static const _resendAfter = 30;

  final _code = TextEditingController();
  int _wait = _resendAfter;
  Timer? _timer;
  bool _verifying = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _wait = _resendAfter);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _wait--);
      if (_wait <= 0) t.cancel();
    });
  }

  Future<void> _verify() async {
    if (_code.text.length != 6) throw const AppException('Enter the 6-digit code.');
    if (widget.isEmail) {
      await backend.verifyEmailCode(widget.target, _code.text);
    } else {
      await backend.verifyPhoneCode(widget.target, _code.text);
    }
    // Back to the root: the app moves on to account set-up by itself.
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _verifyQuietly() async {
    if (_verifying) return;
    _verifying = true;
    try {
      await _verify();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      _verifying = false;
    }
  }

  Future<void> _resend() async {
    try {
      if (widget.isEmail) {
        await backend.sendEmailCode(widget.target);
      } else {
        await backend.sendPhoneCode(widget.target);
      }
      _startCountdown();
      if (mounted) showSnack(context, 'New code sent');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final demoHint = backend.isDemo ? ' In the demo, any 6 digits work.' : '';
    return AuthFormPage(
      title: 'Enter the code',
      message: widget.isEmail
          ? 'We emailed a 6-digit code to ${widget.target}.$demoHint'
          : 'We texted a 6-digit code to ${widget.target}.$demoHint',
      children: [
        CodeField(
          controller: _code,
          onChanged: (v) {
            if (v.length == 6) _verifyQuietly();
          },
        ),
        const SizedBox(height: AppSpace.xl),
        BusyButton(label: 'Continue', onPressed: _verify),
        const SizedBox(height: AppSpace.sm),
        Center(
          child: TextButton(
            onPressed: _wait > 0 ? null : _resend,
            child: Text(_wait > 0 ? 'Resend code in ${_wait}s' : 'Resend code'),
          ),
        ),
      ],
    );
  }
}
