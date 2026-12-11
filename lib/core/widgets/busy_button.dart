import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'feedback.dart';

/// Visual weight of a filled button.
enum ButtonKind {
  /// Asphalt. The default action on a screen.
  primary(AppColors.ink, Colors.white),

  /// Black. "Get help" moments: search, request, accept.
  accent(AppColors.ink, Colors.white),

  /// White, for buttons that sit on a dark (ink) background.
  onDark(Colors.white, AppColors.ink),

  /// Black. Releasing or finishing something that involves money.
  success(AppColors.ink, Colors.white);

  const ButtonKind(this.background, this.foreground);
  final Color background;
  final Color foreground;

  ButtonStyle get style => ElevatedButton.styleFrom(backgroundColor: background, foregroundColor: foreground);
}

/// Filled button that runs an async action, shows a spinner while it runs,
/// and turns any thrown error into a snackbar.
class BusyButton extends StatefulWidget {
  const BusyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = ButtonKind.primary,
  });

  final String label;
  final Future<void> Function()? onPressed;
  final IconData? icon;
  final ButtonKind kind;

  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;

  Future<void> _run() async {
    if (_busy || widget.onPressed == null) return;
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.kind.foreground;
    return ElevatedButton(
      onPressed: widget.onPressed == null ? null : _run,
      style: widget.kind == ButtonKind.primary ? null : widget.kind.style,
      child: _busy
          ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[Icon(widget.icon, size: 20), const SizedBox(width: 8)],
                Flexible(child: Text(widget.label, overflow: TextOverflow.ellipsis)),
              ],
            ),
    );
  }
}
