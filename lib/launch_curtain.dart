import 'package:material_ui/material_ui.dart';

/// Fades the opening scene over already painted content.
class LaunchCurtain extends StatefulWidget {
  const LaunchCurtain({
    super.key,
    required this.visible,
    required this.content,
    required this.curtain,
  });

  final bool visible;
  final Widget content;
  final Widget curtain;

  @override
  State<LaunchCurtain> createState() => _LaunchCurtainState();
}

class _LaunchCurtainState extends State<LaunchCurtain> {
  late bool _keepCurtain = widget.visible;
  int _generation = 0;

  @override
  void didUpdateWidget(covariant LaunchCurtain oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !oldWidget.visible) {
      _keepCurtain = true;
      _generation++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          ignoring: widget.visible,
          child: ExcludeSemantics(
            excluding: widget.visible,
            child: widget.content,
          ),
        ),
        if (_keepCurtain && (widget.visible || !reduced))
          IgnorePointer(
            ignoring: !widget.visible,
            child: AnimatedOpacity(
              opacity: widget.visible ? 1 : 0,
              duration: reduced
                  ? Duration.zero
                  : const Duration(milliseconds: 210),
              curve: Curves.easeInOutCubic,
              onEnd: () {
                if (!widget.visible && _keepCurtain) {
                  setState(() => _keepCurtain = false);
                }
              },
              child: KeyedSubtree(
                key: ValueKey(_generation),
                child: widget.curtain,
              ),
            ),
          ),
      ],
    );
  }
}
