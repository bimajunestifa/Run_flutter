import 'package:material_ui/material_ui.dart';

import 'runner_assembly.dart';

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
    duration: const Duration(milliseconds: 2440),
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
            child: Semantics(
              image: true,
              label: 'Logo coTaRun',
              child: SizedBox(
                width: 260,
                height: 248,
                child: RepaintBoundary(
                  child: CustomPaint(painter: RunnerAssembly(_animation)),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
