import 'run_metrics.dart';

class TrainingTotals {
  const TrainingTotals({
    this.meters = 0,
    this.duration = Duration.zero,
    this.count = 0,
  });
  final double meters;
  final Duration duration;
  final int count;

  TrainingTotals add(RunSummary run) => TrainingTotals(
    meters: meters + run.meters,
    duration: duration + run.duration,
    count: count + 1,
  );
}

class TrainingWeek {
  const TrainingWeek(this.start, this.totals);
  final DateTime start;
  final TrainingTotals totals;
  String get label => '${start.day}/${start.month}';
}

class TrainingStats {
  TrainingStats(List<RunSummary> runs, DateTime now)
    : currentWeek = _monday(now) {
    for (final run in runs) {
      totals = totals.add(run);
      if (longest == null || run.meters > longest!.meters) longest = run;
      if (run.meters >= 1000 &&
          run.duration > Duration.zero &&
          (fastest == null || _pace(run) < _pace(fastest!))) {
        fastest = run;
      }
      final week = _monday(run.date);
      _weeks[week] = (_weeks[week] ?? const TrainingTotals()).add(run);
      if (run.meters > 0 && run.duration > Duration.zero) {
        _activeWeeks.add(week);
      }
    }
  }

  final DateTime currentWeek;
  final _weeks = <DateTime, TrainingTotals>{};
  final _activeWeeks = <DateTime>{};
  TrainingTotals totals = const TrainingTotals();
  RunSummary? longest;
  RunSummary? fastest;

  static double _pace(RunSummary run) =>
      run.duration.inMilliseconds / run.meters;
  static DateTime _monday(DateTime time) {
    final local = time.toLocal();
    return DateTime(local.year, local.month, local.day - local.weekday + 1);
  }

  DateTime _offset(int weeks) => DateTime(
    currentWeek.year,
    currentWeek.month,
    currentWeek.day + weeks * 7,
  );

  TrainingTotals get thisWeek => _weeks[currentWeek] ?? const TrainingTotals();

  List<TrainingWeek> recentWeeks(int count) => [
    for (var index = 1 - count; index <= 0; index++)
      TrainingWeek(
        _offset(index),
        _weeks[_offset(index)] ?? const TrainingTotals(),
      ),
  ];

  int get streak {
    var index = _activeWeeks.contains(currentWeek) ? 0 : -1;
    var count = 0;
    while (_activeWeeks.contains(_offset(index))) {
      count++;
      index--;
    }
    return count;
  }
}
