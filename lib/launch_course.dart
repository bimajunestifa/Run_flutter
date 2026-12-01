import 'package:material_ui/material_ui.dart';

/// Three strokes converge towards the runner mark and fade beneath it.
class LaunchCourse extends CustomPainter {
  LaunchCourse(this.motion) : super(repaint: motion);
  final Animation<double> motion;

  @override
  void paint(Canvas canvas, Size size) {
    if (motion.value >= .75) return;
    canvas.save();
    canvas.scale(size.width / 260, size.height / 248);
    final fade = 1 - ((motion.value - .36) / .39).clamp(0.0, 1.0);
    for (var index = 0; index < 3; index++) {
      final start = index * .055;
      final progress = Curves.easeInOutCubic.transform(
        ((motion.value - start) / .46).clamp(0.0, 1.0),
      );
      if (progress == 0) continue;
      final x = index * 21.0;
      final path = Path()
        ..moveTo(60 + x, 232)
        ..cubicTo(63 + x, 199, 81 + x, 189, 89 + x, 171)
        ..cubicTo(102 + x, 137, 138 + x, 130, 153 + x, 88);
      final metric = path.computeMetrics().first;
      final length = metric.length * progress;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = index == 1 ? 4 : 2.4
        ..color = const Color(0xff476c82)
            .withValues(alpha: fade * (index == 1 ? .59 : .32));
      canvas.drawPath(metric.extractPath(0, length), paint);
      final tip = metric.getTangentForOffset(length)?.position;
      if (tip != null) {
        canvas.drawCircle(
          tip,
          index == 1 ? 3.5 : 2.3,
          Paint()
            ..color = const Color(0xff102843).withValues(alpha: fade * .63),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant LaunchCourse old) => old.motion != motion;
}
