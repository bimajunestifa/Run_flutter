import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'runner_assembly.dart';

class LaunchScreen extends StatefulWidget {
  const LaunchScreen({super.key, required this.onReady});
  final VoidCallback onReady;

  @override
  State<LaunchScreen> createState() => _LaunchScreenState();
}

class _LaunchScreenState extends State<LaunchScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1240),
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _firstFrameReady = false;
  bool _queued = false;
  bool _reduceMotion = false;
  bool _complete = false;
  Timer? _staticHold;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    _animation.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_reduceMotion) _finish();
    });
    binding.addPostFrameCallback((_) async {
      if (binding is WidgetsFlutterBinding) {
        await binding.waitUntilFirstFrameRasterized;
      }
      if (!mounted) return;
      _firstFrameReady = true;
      _startOnVisibleFrame();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  bool get _visible {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  void _startOnVisibleFrame() {
    if (!_firstFrameReady || !_visible || _queued || _complete) return;
    _queued = true;
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      _queued = false;
      if (!mounted || !_visible || _complete) return;
      if (_reduceMotion) {
        _animation.value = 1;
        _staticHold ??= Timer(const Duration(milliseconds: 260), _finish);
      } else if (_animation.isCompleted) {
        _finish();
      } else {
        _animation.forward();
      }
    });
    binding.ensureVisualUpdate();
  }

  void _finish() {
    if (!mounted || !_visible || _complete) return;
    _complete = true;
    widget.onReady();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startOnVisibleFrame();
    } else {
      _animation.stop();
      _staticHold?.cancel();
      _staticHold = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _staticHold?.cancel();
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
