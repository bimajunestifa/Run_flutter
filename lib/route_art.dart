import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tracker.dart';

class RouteArt extends CustomPainter {
  RouteArt({
    required this.route,
    required this.color,
    required this.gridColor,
    this.progress = 1,
    this.stroke = 4,
    this.highlight = true,
  });

  final RunRoute route;
  final Color color;
  final Color gridColor;
  final double progress;
  final double stroke;
  final bool highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    const spacing = 19.0;
    for (var x = size.width % spacing / 2; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = size.height % spacing / 2; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final points = route.expand((segment) => segment);
    if (points.isEmpty || size.shortestSide <= 26 || progress <= 0) return;
    final first = points.first;
    var minX = first.x, maxX = first.x, minY = first.y, maxY = first.y;
    for (final point in points) {
      minX = math.min(minX, point.x);
      maxX = math.max(maxX, point.x);
      minY = math.min(minY, point.y);
      maxY = math.max(maxY, point.y);
    }
    final scale = math.min(
      (size.width - 26) / math.max(1, maxX - minX),
      (size.height - 26) / math.max(1, maxY - minY),
    );
    Offset project(RoutePoint point) =>
        size.center(Offset.zero) +
        Offset(
          (point.x - (maxX + minX) / 2) * scale,
          (point.y - (maxY + minY) / 2) * scale,
        );
    final path = Path();
    for (final segment in route) {
      if (segment.length > 1) {
        path.addPolygon(segment.map(project).toList(), false);
      }
    }
    final metrics = path.computeMetrics().toList();
    var remaining =
        metrics.fold(0.0, (sum, metric) => sum + metric.length) * progress;
    final trace = Path();
    var tip = project(first);
    for (final metric in metrics) {
      if (remaining <= 0) break;
      final length = math.min(remaining, metric.length);
      trace.addPath(metric.extractPath(0, length), Offset.zero);
      tip = metric.getTangentForOffset(length)?.position ?? tip;
      remaining -= length;
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    if (highlight) {
      canvas.drawPath(
        trace,
        paint
          ..color = color.withValues(alpha: .19)
          ..strokeWidth = stroke + 7,
      );
    }
    canvas.drawPath(
      trace,
      paint
        ..color = color
        ..strokeWidth = stroke,
    );
    if (highlight) {
      canvas.drawCircle(tip, stroke + 2, Paint()..color = color);
      canvas.drawCircle(
        tip,
        stroke * .55,
        Paint()..color = const Color(0xfffbf9ea),
      );
    } else if (metrics.isEmpty) {
      canvas.drawCircle(tip, stroke / 2, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant RouteArt old) =>
      old.route != route ||
      old.progress != progress ||
      old.color != color ||
      old.gridColor != gridColor ||
      old.stroke != stroke ||
      old.highlight != highlight;
}
