import 'package:flutter/material.dart';

import '../config/env.dart';
import '../theme/app_colors.dart';

/// In demo builds, adds a slim "sample data" strip above [child] so nobody
/// mistakes the demo for the real thing. In real builds it returns [child].
class DemoFrame extends StatelessWidget {
  const DemoFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!Env.demo) return child;
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: AppColors.signal,
          child: const SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 3),
              child: Text(
                'Demo: sample data, no real money',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ink),
              ),
            ),
          ),
        ),
        // The strip already sits below the status bar.
        Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: child)),
      ],
    );
  }
}
