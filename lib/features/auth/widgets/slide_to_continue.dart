import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Pill-shaped "slide to continue" control for the intro screens. Drag the
/// white knob to the end to confirm; letting go early puts it back. Tapping
/// the knob works too, so it stays usable without a drag gesture.
class SlideToContinue extends StatefulWidget {
  const SlideToContinue({super.key, required this.label, required this.onCompleted});

  final String label;
  final VoidCallback onCompleted;

  @override
  State<SlideToContinue> createState() => _SlideToContinueState();
}

class _SlideToContinueState extends State<SlideToContinue> {
  static const _height = 64.0;
  static const _inset = 6.0;
  static const _knob = _height - _inset * 2;

  /// How far the knob has been dragged from the left end, in pixels.
  double _drag = 0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxDrag = (constraints.maxWidth - _knob - _inset * 2).clamp(0.0, double.infinity);
        final progress = maxDrag == 0 ? 0.0 : (_drag / maxDrag).clamp(0.0, 1.0);
        final fade = 1 - progress;

        return Semantics(
          button: true,
          label: widget.label,
          onTap: widget.onCompleted,
          child: Container(
            height: _height,
            decoration: BoxDecoration(
              color: AppColors.inkRaised,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: AppColors.inkLine),
            ),
            child: Stack(
              children: [
                Center(
                  child: Opacity(
                    opacity: fade,
                    child: Text(
                      widget.label,
                      style: const TextStyle(
                        fontFamily: AppText.family,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 22,
                  top: 0,
                  bottom: 0,
                  child: Opacity(
                    opacity: fade,
                    child: const Icon(Icons.keyboard_double_arrow_right_rounded, color: AppColors.onInkMuted),
                  ),
                ),
                Positioned(
                  left: _inset + _drag,
                  top: _inset,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onCompleted,
                    onHorizontalDragUpdate: (d) => setState(() => _drag = (_drag + d.delta.dx).clamp(0.0, maxDrag)),
                    onHorizontalDragEnd: (_) {
                      final done = progress >= 0.85;
                      setState(() => _drag = 0);
                      if (done) widget.onCompleted();
                    },
                    onHorizontalDragCancel: () => setState(() => _drag = 0),
                    child: Container(
                      width: _knob,
                      height: _knob,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.arrow_forward_rounded, color: AppColors.ink, size: 24),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
