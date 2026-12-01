import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'run_metrics.dart';
import 'training_stats.dart';

enum _Metric { distance, time, sessions }

class ProfileTrend extends StatefulWidget {
  const ProfileTrend({super.key, required this.stats});
  final TrainingStats stats;

  @override
  State<ProfileTrend> createState() => _ProfileTrendState();
}

class _ProfileTrendState extends State<ProfileTrend> {
  int _count = 12;
  int? _selected;
  _Metric _metric = _Metric.distance;

  double _value(TrainingTotals totals) => switch (_metric) {
    _Metric.distance => totals.meters / 1000,
    _Metric.time => totals.duration.inSeconds / 60,
    _Metric.sessions => totals.count.toDouble(),
  };

  String _reading(TrainingTotals totals) => switch (_metric) {
    _Metric.distance => '${km(totals.meters)} km',
    _Metric.time => clock(totals.duration),
    _Metric.sessions => '${totals.count} lari',
  };

  @override
  Widget build(BuildContext context) {
    final weeks = widget.stats.recentWeeks(_count);
    final index = _selected ?? weeks.length - 1;
    final selected = weeks[index];
    final values = weeks.map((week) => _value(week.totals)).toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xff172f27),
        borderRadius: BorderRadius.circular(23),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tren latihan',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              PopupMenuButton<int>(
                initialValue: _count,
                tooltip: 'Ubah rentang grafik',
                onSelected: (count) => setState(() {
                  _count = count;
                  _selected = null;
                }),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 12, child: Text('12 minggu')),
                  PopupMenuItem(value: 24, child: Text('24 minggu')),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(7),
                  child: Text(
                    '$_count minggu ▾',
                    style: const TextStyle(
                      color: lime,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              for (final (metric, title) in [
                (_Metric.distance, 'Jarak'),
                (_Metric.time, 'Durasi'),
                (_Metric.sessions, 'Aktivitas'),
              ])
                ChoiceChip(
                  label: Text(title),
                  selected: metric == _metric,
                  selectedColor: lime,
                  backgroundColor: const Color(0xffeff4e6),
                  onSelected: (_) => setState(() => _metric = metric),
                ),
            ],
          ),
          const SizedBox(height: 9),
          LayoutBuilder(
            builder: (context, layout) {
              void choose(double x) => setState(() {
                final fraction = ((x - 9) / math.max(1, layout.maxWidth - 18))
                    .clamp(0, 1);
                _selected = (fraction * (weeks.length - 1)).round();
              });
              return Semantics(
                label: 'Grafik latihan mingguan',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (event) => choose(event.localPosition.dx),
                  onHorizontalDragUpdate: (event) =>
                      choose(event.localPosition.dx),
                  child: CustomPaint(
                    size: Size(layout.maxWidth, 132),
                    painter: _TrendPainter(values: values, selected: index),
                  ),
                ),
              );
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final week in [
                weeks.first,
                weeks[weeks.length ~/ 2],
                weeks.last,
              ])
                Text(
                  week.label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xffb4c6bb),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded, color: lime),
                tooltip: 'Minggu sebelumnya',
                onPressed: index > 0
                    ? () => setState(() => _selected = index - 1)
                    : null,
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    '${selected.label}  ·  ${_reading(selected.totals)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, color: lime),
                tooltip: 'Minggu berikutnya',
                onPressed: index < weeks.length - 1
                    ? () => setState(() => _selected = index + 1)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter({required this.values, required this.selected});
  final List<double> values;
  final int selected;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 9.0;
    final bottom = size.height - inset;
    final ceiling = math.max(1.0, values.reduce(math.max));
    final points = List.generate(
      values.length,
      (i) => Offset(
        inset + (size.width - inset * 2) * i / (values.length - 1),
        bottom - (bottom - inset) * values[i] / ceiling,
      ),
    );
    final rule = Paint()..color = const Color(0xff3d594d);
    for (var i = 0; i < 4; i++) {
      final y = inset + i * (bottom - inset) / 3;
      canvas.drawLine(Offset(inset, y), Offset(size.width - inset, y), rule);
    }
    final fill = Path()
      ..addPolygon([
        ...points,
        Offset(points.last.dx, bottom),
        Offset(points.first.dx, bottom),
      ], true);
    canvas.drawPath(
      fill,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x6ba3dd77), Color(0x00a3dd77)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      Path()..addPolygon(points, false),
      Paint()
        ..color = lime
        ..strokeWidth = 2.6
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    final dot = points[selected];
    canvas.drawLine(
      Offset(dot.dx, inset),
      Offset(dot.dx, bottom),
      Paint()..color = const Color(0xff7e9e87),
    );
    canvas.drawCircle(dot, 7, Paint()..color = const Color(0xff254b39));
    canvas.drawCircle(dot, 4.1, Paint()..color = const Color(0xffffa273));
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) =>
      old.selected != selected || old.values != values;
}
