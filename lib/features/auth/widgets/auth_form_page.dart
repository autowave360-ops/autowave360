import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';

/// Shared layout for sign-in screens: round back button, big title, short
/// explanation, then the form.
class AuthFormPage extends StatelessWidget {
  const AuthFormPage({super.key, required this.title, this.message, required this.children, this.actions = const []});

  final String title;
  final String? message;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 68,
        leading: Navigator.canPop(context)
            ? const Padding(padding: EdgeInsets.only(left: AppSpace.page), child: RoundBackButton())
            : null,
        actions: actions,
      ),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.lg, AppSpace.xl, AppSpace.xl),
          children: [
            Text(title, style: AppText.h1.copyWith(fontSize: 32)),
            if (message != null) ...[
              const SizedBox(height: 10),
              Text(message!, style: AppText.body.copyWith(color: AppColors.muted, fontSize: 16)),
            ],
            const SizedBox(height: 28),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// A thin "or" divider between the main action and the alternatives.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key, this.text = 'or'});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
          child: Text(text, style: AppText.small),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}
