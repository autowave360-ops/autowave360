import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../widgets/slide_to_continue.dart';
import 'sign_up_screen.dart';

class _Slide {
  const _Slide({required this.image, required this.title, required this.body});

  final String image;
  final String title;
  final String body;
}

/// The photos live in assets/images/intro/. A slide whose file is missing
/// shows a plain dark background instead of breaking.
const _slides = [
  _Slide(
    image: 'assets/images/intro/inro-one.jfif',
    title: 'Help is one\ntap away',
    body: 'Stuck on the road? Find a trusted mechanic near you in seconds.',
  ),
  _Slide(
    image: 'assets/images/intro/intro-three.jfif',
    title: 'Watch them\ncome to you',
    body: 'Follow your mechanic live on the map as they drive to your car.',
  ),
  _Slide(
    image: 'assets/images/intro/intro-two.jfif',
    title: 'Pay with\npeace of mind',
    body: 'Your money sits safely in escrow and is released only when the job is done.',
  ),
];

/// The first thing a signed-out user sees: four swipeable screens, then on to
/// sign-in. Swipe, tap Skip, or slide the pill at the bottom.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _controller = PageController();
  int _page = 0;

  bool get _isLast => _page == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SignUpScreen()));

  void _advance() {
    if (_isLast) {
      _finish();
    } else {
      _controller.nextPage(duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottomInset = media.padding.bottom;
    const controlsHeight = 64.0;
    final controlsBottom = bottomInset + AppSpace.xl;
    // Space the page keeps clear for the slide control.
    final reserved = controlsHeight + controlsBottom + AppSpace.xl;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.ink,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            const dotsTop = 20.0;
            const dotsHeight = 8.0;
            final textTop = dotsTop + dotsHeight + AppSpace.xl;
            // The photo takes about 58% of the screen, but gives way on short
            // phones so a two-line title and three-line body always fit.
            const textBudget = 175.0;
            final imageHeight = (constraints.maxHeight - reserved - textTop - textBudget)
                .clamp(200.0, constraints.maxHeight * 0.58);

            return Stack(
              children: [
                PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, i) {
                    final slide = _slides[i];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: imageHeight,
                          child: _SlideImage(controller: _controller, index: i, width: width, path: slide.image, page: _page),
                        ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(AppSpace.xl, textTop, AppSpace.xl, reserved),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(slide.title, style: AppText.h1.copyWith(color: Colors.white, fontSize: 32)),
                                const SizedBox(height: AppSpace.md),
                                Text(slide.body, style: AppText.body.copyWith(color: AppColors.onInkMuted, fontSize: 15.5)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                // Page dots stay put while the pages slide under them.
                Positioned(
                  left: AppSpace.xl,
                  top: imageHeight + dotsTop,
                  child: _Dots(controller: _controller, count: _slides.length, initial: _page),
                ),
                Positioned(
                  top: media.padding.top + AppSpace.md,
                  right: AppSpace.lg,
                  child: _isLast
                      ? const SizedBox.shrink()
                      : TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: const Color(0x66000000),
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                            shape: const StadiumBorder(),
                          ),
                          onPressed: _finish,
                          child: const Text('Skip'),
                        ),
                ),
                Positioned(
                  left: AppSpace.xl,
                  right: AppSpace.xl,
                  bottom: controlsBottom,
                  child: SlideToContinue(label: _isLast ? 'Get Started' : 'Next', onCompleted: _advance),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A slide's photo. It moves a little slower than the page as you swipe, and
/// fades into black at the bottom so the text below stays readable.
class _SlideImage extends StatelessWidget {
  const _SlideImage({
    required this.controller,
    required this.index,
    required this.width,
    required this.path,
    required this.page,
  });

  final PageController controller;
  final int index;
  final double width;
  final String path;
  final int page;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: controller,
            builder: (context, child) {
              final current = controller.hasClients && controller.position.haveDimensions
                  ? (controller.page ?? page.toDouble())
                  : page.toDouble();
              return OverflowBox(
                maxWidth: width * 1.4,
                child: Transform.translate(offset: Offset((current - index) * width * 0.2, 0), child: child),
              );
            },
            child: SizedBox(
              width: width * 1.4,
              child: Image.asset(
                path,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                errorBuilder: (context, error, stack) => const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.inkRaised, AppColors.ink],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 170,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x000A0A0A), AppColors.ink],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dots that stretch and shrink as the pages scroll.
class _Dots extends StatelessWidget {
  const _Dots({required this.controller, required this.count, required this.initial});

  final PageController controller;
  final int count;
  final int initial;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final current = controller.hasClients && controller.position.haveDimensions
            ? (controller.page ?? initial.toDouble())
            : initial.toDouble();
        return Row(
          children: [
            for (var i = 0; i < count; i++)
              Container(
                width: 8 + 16 * (1 - (current - i).abs()).clamp(0.0, 1.0),
                height: 8,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: Color.lerp(AppColors.inkLine, Colors.white, (1 - (current - i).abs()).clamp(0.0, 1.0)),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        );
      },
    );
  }
}
