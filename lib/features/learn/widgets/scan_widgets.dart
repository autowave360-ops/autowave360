import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// A spot to outline on a photo.
class ScanMark {
  const ScanMark({required this.number, required this.region, this.selected = false});

  final int number;

  /// Fractions of the photo's width and height (0..1).
  final Rect region;
  final bool selected;
}

/// A photo with numbered outlines drawn where the AI thinks the problems are.
/// The boxes are positioned on the photo itself, so they line up whatever
/// size the photo is shown at.
class ScanPhotoView extends StatefulWidget {
  const ScanPhotoView({super.key, required this.bytes, this.marks = const [], this.maxHeight = 420});

  final Uint8List bytes;
  final List<ScanMark> marks;
  final double maxHeight;

  @override
  State<ScanPhotoView> createState() => _ScanPhotoViewState();
}

class _ScanPhotoViewState extends State<ScanPhotoView> {
  double? _ratio;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  @override
  void didUpdateWidget(ScanPhotoView old) {
    super.didUpdateWidget(old);
    if (!identical(old.bytes, widget.bytes)) _measure();
  }

  Future<void> _measure() async {
    try {
      final image = await decodeImageFromList(widget.bytes);
      if (mounted) setState(() => _ratio = image.width / image.height);
    } catch (_) {
      if (mounted) setState(() => _ratio = 4 / 3);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ratio = _ratio;
    if (ratio == null) {
      return SizedBox(height: widget.maxHeight * 0.6, child: const Center(child: CircularProgressIndicator()));
    }
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.surface),
          child: AspectRatio(
            aspectRatio: ratio,
            child: LayoutBuilder(
              builder: (context, c) => Stack(
                children: [
                  Positioned.fill(child: Image.memory(widget.bytes, fit: BoxFit.fill, gaplessPlayback: true)),
                  for (final m in widget.marks)
                    Positioned(
                      left: m.region.left * c.maxWidth,
                      top: m.region.top * c.maxHeight,
                      width: m.region.width * c.maxWidth,
                      height: m.region.height * c.maxHeight,
                      child: _MarkBox(mark: m),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MarkBox extends StatelessWidget {
  const _MarkBox({required this.mark});

  final ScanMark mark;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: mark.selected ? const Color(0x24FFFFFF) : null,
              border: Border.all(color: Colors.white, width: mark.selected ? 3.5 : 2.5),
              boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 6)],
            ),
          ),
        ),
        Positioned(
          left: 6,
          top: 6,
          child: Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: Text(
              '${mark.number}',
              style: const TextStyle(fontFamily: AppText.family, fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink),
            ),
          ),
        ),
      ],
    );
  }
}

/// Wraps [child] with a white line that sweeps up and down while the AI works.
class ScanSweep extends StatefulWidget {
  const ScanSweep({super.key, required this.child});

  final Widget child;

  @override
  State<ScanSweep> createState() => _ScanSweepState();
}

class _ScanSweepState extends State<ScanSweep> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => LayoutBuilder(
                builder: (context, box) {
                  final y = Curves.easeInOut.transform(_c.value) * box.maxHeight;
                  return Stack(
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        top: math.max(0, y - 70),
                        height: math.min(70, y),
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x00FFFFFF), Color(0x40FFFFFF)],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        top: y - 1,
                        height: 2,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            boxShadow: [BoxShadow(color: Color(0xCCFFFFFF), blurRadius: 12, spreadRadius: 1)],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Dims everything outside [frame] and draws white corner brackets, like a
/// viewfinder.
class ViewfinderPainter extends CustomPainter {
  const ViewfinderPainter(this.frame);

  final Rect frame;

  static const _radius = 26.0;
  static const _arm = 38.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(frame, const Radius.circular(_radius));
    final dim = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(rrect);
    canvas.drawPath(dim, Paint()..color = const Color(0x8C000000));

    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    final l = frame.left, t = frame.top, r = frame.right, b = frame.bottom;
    const rad = _radius;
    final path = Path()
      // top-left
      ..moveTo(l, t + _arm)
      ..lineTo(l, t + rad)
      ..arcTo(Rect.fromLTWH(l, t, rad * 2, rad * 2), math.pi, math.pi / 2, false)
      ..lineTo(l + _arm, t)
      // top-right
      ..moveTo(r - _arm, t)
      ..lineTo(r - rad, t)
      ..arcTo(Rect.fromLTWH(r - rad * 2, t, rad * 2, rad * 2), -math.pi / 2, math.pi / 2, false)
      ..lineTo(r, t + _arm)
      // bottom-right
      ..moveTo(r, b - _arm)
      ..lineTo(r, b - rad)
      ..arcTo(Rect.fromLTWH(r - rad * 2, b - rad * 2, rad * 2, rad * 2), 0, math.pi / 2, false)
      ..lineTo(r - _arm, b)
      // bottom-left
      ..moveTo(l + _arm, b)
      ..lineTo(l + rad, b)
      ..arcTo(Rect.fromLTWH(l, b - rad * 2, rad * 2, rad * 2), math.pi / 2, math.pi / 2, false)
      ..lineTo(l, b - _arm);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(ViewfinderPainter old) => old.frame != frame;
}

/// Decodes [bytes] just to check they are a readable image.
Future<bool> isReadableImage(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 32);
    codec.dispose();
    return true;
  } catch (_) {
    return false;
  }
}
