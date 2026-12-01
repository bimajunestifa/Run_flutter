import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'tracker.dart';

class WeeklyActivity extends StatelessWidget {
  const WeeklyActivity({super.key, required this.runs, required this.targetKm});
  final List<RunSummary> runs;
  final int targetKm;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final monday = DateTime(
      today.year,
      today.month,
      today.day - today.weekday + 1,
    );
    final nextWeek = DateTime(monday.year, monday.month, monday.day + 7);
    final days = List<double>.filled(7, 0);
    var count = 0;
    for (final run in runs) {
      final date = run.date.toLocal();
      if (date.isBefore(monday) || !date.isBefore(nextWeek)) continue;
      days[date.weekday - 1] += run.meters;
      count++;
    }
    final meters = days.reduce((a, b) => a + b);
    final maxDay = days.reduce(math.max);
    final ratio = (meters / (targetKm * 1000)).clamp(0.0, 1.0);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 480);
    const labels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xffe9eedf),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${km(meters)} km',
            style: const TextStyle(
              fontSize: 33,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.5,
              height: 1.03,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '$count lari · target $targetKm km',
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 12),
          TweenAnimationBuilder<double>(
            tween: Tween(end: ratio),
            duration: duration,
            curve: Curves.easeOutCubic,
            builder: (_, progress, _) => LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: const Color(0xffcbd6c4),
              color: ink,
              borderRadius: BorderRadius.circular(4),
              semanticsLabel: 'Progres target mingguan',
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(7, (index) {
              final value = maxDay == 0 ? 0.0 : days[index] / maxDay;
              final current = today.weekday == index + 1;
              return Expanded(
                child: Semantics(
                  label: '${labels[index]}, ${km(days[index])} kilometer',
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      SizedBox(
                        height: 56,
                        width: 21,
                        child: Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: const Color(0xffdce4d0),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            TweenAnimationBuilder<double>(
                              tween: Tween(end: value),
                              duration: duration,
                              curve: Curves.easeOutCubic,
                              builder: (_, fraction, _) => Container(
                                height: fraction == 0
                                    ? (current ? 4 : 0)
                                    : 5 + 51 * fraction,
                                decoration: BoxDecoration(
                                  color: current
                                      ? const Color(0xffb5dd62)
                                      : const Color(0xff49715a),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        labels[index],
                        style: TextStyle(
                          fontSize: 11,
                          color: current ? ink : muted,
                          fontWeight: current
                              ? FontWeight.w900
                              : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
