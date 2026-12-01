import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The six filled contours of the launcher symbol.
class RunnerAssembly extends CustomPainter {
  RunnerAssembly(this.motion) : super(repaint: motion);
  final Animation<double> motion;

  static final _parts = <Path>[
    Path()
      ..moveTo(56, 16)
      ..cubicTo(60, 12, 59, 6, 64, 3)
      ..cubicTo(70, 0, 78, 1, 81, 7)
      ..cubicTo(86, 15, 81, 22, 73, 27)
      ..lineTo(69, 22)
      ..cubicTo(76, 18, 78, 14, 75, 10)
      ..cubicTo(71, 6, 66, 8, 65, 13)
      ..lineTo(63, 19)
      ..close(),
    Path()
      ..moveTo(22, 33)
      ..cubicTo(33, 20, 48, 16, 59, 19)
      ..cubicTo(73, 21, 77, 32, 70, 43)
      ..cubicTo(65, 51, 58, 56, 56, 65)
      ..cubicTo(54, 78, 69, 88, 78, 98)
      ..lineTo(68, 98)
      ..cubicTo(56, 87, 46, 77, 49, 64)
      ..cubicTo(51, 54, 58, 47, 64, 39)
      ..cubicTo(69, 32, 65, 26, 57, 25)
      ..cubicTo(44, 23, 33, 30, 27, 39)
      ..cubicTo(24, 43, 18, 39, 22, 33)
      ..close(),
    Path()
      ..moveTo(74, 35)
      ..cubicTo(78, 40, 82, 40, 87, 36)
      ..lineTo(95, 27)
      ..cubicTo(98, 24, 102, 27, 100, 31)
      ..lineTo(91, 43)
      ..cubicTo(85, 49, 77, 49, 71, 44)
      ..close(),
    Path()
      ..moveTo(49, 28)
      ..lineTo(56, 28)
      ..cubicTo(54, 38, 49, 43, 41, 51)
      ..cubicTo(32, 61, 31, 71, 24, 75)
      ..cubicTo(18, 79, 15, 77, 12, 86)
      ..lineTo(8, 98)
      ..lineTo(2, 98)
      ..lineTo(7, 81)
      ..cubicTo(11, 72, 15, 72, 21, 69)
      ..cubicTo(25, 66, 25, 59, 32, 50)
      ..cubicTo(39, 41, 47, 37, 49, 28)
      ..close(),
    Path()
      ..moveTo(52, 47)
      ..cubicTo(44, 56, 43, 64, 42, 71)
      ..cubicTo(41, 80, 34, 85, 36, 98)
      ..lineTo(26, 98)
      ..cubicTo(25, 87, 30, 80, 34, 74)
      ..cubicTo(38, 67, 36, 62, 43, 55)
      ..close(),
    Path()
      ..moveTo(61, 55)
      ..cubicTo(62, 58, 64, 61, 67, 64)
      ..lineTo(101, 98)
      ..lineTo(91, 98)
      ..lineTo(62, 70)
      ..cubicTo(57, 65, 58, 60, 61, 55)
      ..close(),
  ];

  static const _entries = [
    (offset: Offset(29, -33), turn: .24, delay: .07),
    (offset: Offset(-37, -17), turn: -.23, delay: .02),
    (offset: Offset(39, -11), turn: .27, delay: .1),
    (offset: Offset(-31, 32), turn: .20, delay: .05),
    (offset: Offset(-2, 36), turn: -.18, delay: .11),
    (offset: Offset(30, 26), turn: -.22, delay: .08),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 165;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(-52, -50);
    final paint = Paint();

    for (var index = 0; index < _parts.length; index++) {
      final path = _parts[index];
      final entry = _entries[index];
      final progress = ((motion.value - entry.delay) / (.88 - entry.delay))
          .clamp(0.0, 1.0);
      final distance = 1 - Curves.easeInOutCubic.transform(progress);
      final opacity =
          .34 +
          .66 * Curves.easeOut.transform((progress / .28).clamp(0.0, 1.0));
      final center = path.getBounds().center;
      final drift = entry.offset * distance;
      canvas.save();
      canvas.translate(center.dx + drift.dx, center.dy + drift.dy);
      canvas.rotate(entry.turn * distance);
      canvas.scale(1 - .13 * distance);
      canvas.translate(-center.dx, -center.dy);
      canvas.drawPath(
        path,
        paint..color = const Color(0xff102843).withValues(alpha: opacity),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant RunnerAssembly old) => old.motion != motion;
}
