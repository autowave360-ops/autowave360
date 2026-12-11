import 'package:flutter/material.dart';

import '../../../../core/widgets/widgets.dart';

/// End states that need no map: declined, no response, cancelled, not found.
class RequestOutcomeView extends StatelessWidget {
  const RequestOutcomeView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: EmptyState(
          icon: icon,
          title: title,
          message: message,
          action: ElevatedButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: Text(actionLabel),
          ),
        ),
      ),
    );
  }
}
