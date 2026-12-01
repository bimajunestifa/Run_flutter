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
    duration: const Duration(milliseconds: 2700),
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
    backgroundColor: const Color(0xff142e24),
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-.25, -.43),
          radius: 1.15,
          colors: [Color(0xff274d3b), Color(0xff122a21), Color(0xff0e201a)],
          stops: [0, .69, 1],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(23),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: SizedBox(
                      width: 320,
                      height: 248,
                      child: RepaintBoundary(
                        child: CustomPaint(painter: LaunchCourse(_animation)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _Reveal(
                    motion: _animation,
                    start: .14,
                    end: .62,
                    offset: const Offset(-22, 15),
                    child: const Text(
                      'coTaRun',
                      style: TextStyle(
                        color: Color(0xffeeffcd),
                        fontSize: 67,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -3.5,
                        height: 1.02,
                      ),
                    ),
                  ),
                  const SizedBox(height: 11),
                  _Reveal(
                    motion: _animation,
                    start: .42,
                    end: .76,
                    offset: const Offset(0, 14),
                    child: const Text(
                      'Mulai langkahmu.',
                      style: TextStyle(
                        color: Color(0xffd2e3d5),
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        letterSpacing: .35,
                      ),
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

class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.motion,
    required this.start,
    required this.end,
    required this.offset,
    required this.child,
  });
  final Animation<double> motion;
  final double start;
  final double end;
  final Offset offset;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: motion,
    child: child,
    builder: (context, child) {
      final t = Curves.easeOutCubic.transform(
        ((motion.value - start) / (end - start)).clamp(0, 1),
      );
      return Opacity(
        opacity: t,
        child: Transform.translate(offset: offset * (1 - t), child: child),
      );
    },
  );
}
