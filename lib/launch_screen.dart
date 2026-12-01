import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'launch_course.dart';

class LaunchScreen extends StatefulWidget {
  const LaunchScreen({super.key, required this.onReady});
  final VoidCallback onReady;

  @override
  State<LaunchScreen> createState() => _LaunchScreenState();
}

class _LaunchScreenState extends State<LaunchScreen>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2160),
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduced = MediaQuery.disableAnimationsOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (reduced) {
        _animation.value = 1;
        await Future<void>.delayed(const Duration(milliseconds: 900));
      } else {
        try {
          await _animation.forward().orCancel;
        } on TickerCanceled {
          return;
        }
      }
      if (mounted) widget.onReady();
    });
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xfff1f6f4),
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -.08),
          radius: .95,
          colors: [Color(0xfffdfefc), Color(0xfff1f6f4), Color(0xffe3eeed)],
          stops: [0, .59, 1],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 260,
              height: 248,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(painter: LaunchCourse(_animation)),
                  ),
                  Center(
                    child: AnimatedBuilder(
                      animation: _animation,
                      child: SvgPicture.asset(
                        'assets/illustrations/cotarun_mark.svg',
                        width: 153,
                        height: 148,
                        semanticsLabel: 'Logo coTaRun',
                      ),
                      builder: (context, mark) {
                        final progress = Curves.easeOutCubic.transform(
                          ((_animation.value - .27) / .43).clamp(0.0, 1.0),
                        );
                        return Transform.translate(
                          offset: Offset(
                            -11 * (1 - progress),
                            9 * (1 - progress),
                          ),
                          child: ClipRect(
                            clipper: _MarkReveal(progress),
                            child: mark,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _MarkReveal extends CustomClipper<Rect> {
  const _MarkReveal(this.progress);
  final double progress;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, size.height * (1 - progress), size.width, size.height);

  @override
  bool shouldReclip(covariant _MarkReveal old) => progress != old.progress;
}
