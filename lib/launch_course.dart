import 'package:material_ui/material_ui.dart';

/// A resolution-independent course graphic for the opening sequence.
class LaunchCourse extends CustomPainter {
  LaunchCourse(this.motion) : super(repaint: motion);
  final Animation<double> motion;

  static const _green = Color(0xffd4fa81);
  static const _orange = Color(0xffffa16b);

  double _phase(double start, double end) => Curves.easeInOutCubic.transform(
    ((motion.value - start) / (end - start)).clamp(0, 1),
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 320, size.height / 248);
    const bounds = Rect.fromLTWH(16, 12, 288, 224);
    final frame = RRect.fromRectAndRadius(bounds, const Radius.circular(28));
    canvas.clipRRect(frame);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff20473a), Color(0xff101f1b)],
        ).createShader(bounds),
    );

    final roads = Paint()
      ..color = const Color(0xff335849)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (var lane = -4; lane <= 10; lane++) {
      final y = lane * 21.0;
      canvas.drawPath(
        Path()
          ..moveTo(6, y + 17)
          ..cubicTo(97, y - 27, 170, y + 65, 318, y + 10),
        roads,
      );
    }
    for (var lane = 0; lane < 10; lane++) {
      final x = lane * 33.0;
      canvas.drawPath(
        Path()
          ..moveTo(x - 42, 13)
          ..quadraticBezierTo(x + 48, 116, x - 7, 236),
        roads,
      );
    }

    final scan = _phase(.06, .75);
    final scanX = 15 + scan * 289;
    if (scan > 0 && scan < 1) {
      final beam = Rect.fromLTWH(scanX - 65, 12, 65, 224);
      canvas.drawRect(
        beam,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x00000000), Color(0x27ccf283)],
          ).createShader(beam),
      );
    }

    final course = Path()
      ..moveTo(61, 173)
      ..cubicTo(83, 173, 97, 158, 107, 143)
      ..quadraticBezierTo(118, 121, 143, 139)
      ..cubicTo(170, 165, 185, 130, 180, 113)
      ..quadraticBezierTo(175, 91, 198, 92)
      ..cubicTo(219, 93, 219, 69, 256, 58);
    final metric = course.computeMetrics().single;
    final length = metric.length * _phase(.04, .61);
    const start = Offset(61, 173);
    const end = Offset(256, 58);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      course,
      pen
        ..color = const Color(0xff527361)
        ..strokeWidth = 2,
    );
    if (length > 0) {
      final trace = metric.extractPath(0, length);
      canvas.drawPath(
        trace,
        pen
          ..color = const Color(0x49c8f575)
          ..strokeWidth = 14,
      );
      canvas.drawPath(
        trace,
        pen
          ..strokeWidth = 5
          ..shader = const LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: [_green, Color(0xfff7f49d), _orange],
          ).createShader(bounds),
      );
      pen.shader = null;
      final tip = metric.getTangentForOffset(length)!.position;
      canvas.drawCircle(
        tip,
        8,
        Paint()..color = _orange.withValues(alpha: .22),
      );
      canvas.drawCircle(tip, 4.6, Paint()..color = const Color(0xffffedde));
    }
    canvas.drawCircle(start, 4, Paint()..color = _green);
    if (motion.value >= .61) {
      final pulse = _phase(.61, .9);
      canvas.drawCircle(
        end,
        6 + pulse * 20,
        pen
          ..color = _orange.withValues(alpha: (1 - pulse) * .65)
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(end, 6, Paint()..color = _orange);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant LaunchCourse oldDelegate) =>
      oldDelegate.motion != motion;
}
