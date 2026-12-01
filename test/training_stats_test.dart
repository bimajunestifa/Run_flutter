import 'package:flutter_runmagig/run_metrics.dart';
import 'package:flutter_runmagig/training_stats.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Weeks group accurate totals, fill gaps, and count a streak', () {
    final stats = TrainingStats([
      RunSummary(DateTime(2026, 12, 1), 2500, const Duration(minutes: 15)),
      RunSummary(DateTime(2026, 11, 29), 1800, const Duration(minutes: 12)),
      RunSummary(DateTime(2026, 11, 19), 1200, const Duration(minutes: 8)),
      RunSummary(DateTime(2026, 11, 1), 0, Duration.zero),
    ], DateTime(2026, 12, 1));
    expect(stats.streak, 3);
    expect(stats.thisWeek.meters, 2500);
    expect(stats.totals.meters, 5500);
    expect(stats.recentWeeks(4).map((week) => week.totals.meters), [
      0,
      1200,
      1800,
      2500,
    ]);
  });

  test('Record pace ignores short and untimed runs', () {
    final now = DateTime(2026, 12, 1);
    final valid = RunSummary(now, 2000, const Duration(minutes: 12));
    final stats = TrainingStats([
      RunSummary(now, 600, const Duration(minutes: 2)),
      RunSummary(now, 3000, Duration.zero),
      valid,
    ], now);
    expect(stats.fastest, valid);
    expect(stats.longest!.meters, 3000);
  });
}
