import 'package:flutter/material.dart';

import '../errors/app_exception.dart';
import '../theme/app_colors.dart';

void showSnack(BuildContext context, String text) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.hideCurrentSnackBar();
  messenger?.showSnackBar(SnackBar(content: Text(text)));
}

void showError(BuildContext context, Object error) => showSnack(context, friendlyError(error));

/// Two-button confirmation. Resolves to true only when the user confirms.
///
/// [confirmLabel] names the action ("Cancel request", "Release payment") so
/// the button says exactly what happens. Set [destructive] for actions that
/// lose something.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  String cancelLabel = 'Not now',
  bool destructive = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(cancelLabel)),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: destructive ? AppColors.alert : AppColors.ink),
          child: Text(confirmLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Dialog with one text field. Resolves to the trimmed text, or null when the
/// user backs out or leaves it empty.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  String? message,
  String? hint,
  String? prefix,
  required String confirmLabel,
  TextInputType keyboardType = TextInputType.text,
  int maxLines = 1,
  bool destructive = false,
}) async {
  final result = await showDialog<String>(
    context: context,
    builder: (_) => _PromptDialog(
      title: title,
      message: message,
      hint: hint,
      prefix: prefix,
      confirmLabel: confirmLabel,
      keyboardType: keyboardType,
      maxLines: maxLines,
      destructive: destructive,
    ),
  );
  return (result == null || result.isEmpty) ? null : result;
}

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.message,
    required this.hint,
    required this.prefix,
    required this.confirmLabel,
    required this.keyboardType,
    required this.maxLines,
    required this.destructive,
  });

  final String title;
  final String? message;
  final String? hint;
  final String? prefix;
  final String confirmLabel;
  final TextInputType keyboardType;
  final int maxLines;
  final bool destructive;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.message != null) ...[Text(widget.message!), const SizedBox(height: 12)],
          TextField(
            controller: _controller,
            autofocus: true,
            maxLines: widget.maxLines,
            keyboardType: widget.keyboardType,
            textCapitalization: widget.maxLines > 1 ? TextCapitalization.sentences : TextCapitalization.none,
            decoration: InputDecoration(hintText: widget.hint, prefixText: widget.prefix, fillColor: AppColors.canvas),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Back')),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          style: TextButton.styleFrom(foregroundColor: widget.destructive ? AppColors.alert : AppColors.ink),
          child: Text(widget.confirmLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
