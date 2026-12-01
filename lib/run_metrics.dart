typedef RoutePoint = ({double x, double y});
typedef RunRoute = List<List<RoutePoint>>;
typedef MapPoint = ({double lat, double lng});
typedef MapRoute = List<List<MapPoint>>;

class RunSummary {
  const RunSummary(
    this.date,
    this.meters,
    this.duration, {
    this.route = const [],
    this.mapRoute = const [],
    this.kmTimes = const [],
  });

  final DateTime date;
  final double meters;
  final Duration duration;
  final RunRoute route;
  final MapRoute mapRoute;

  /// Cumulative active elapsed time at each completed kilometer.
  final List<Duration> kmTimes;

  RunSummary.fromJson(Map<String, dynamic> json)
    : date = DateTime.parse(json['date'] as String),
      meters = (json['meters'] as num).toDouble(),
      duration = Duration(milliseconds: json['duration'] as int),
      kmTimes = [
        for (final milliseconds in (json['kmTimes'] as List? ?? const []))
          Duration(milliseconds: milliseconds as int),
      ],
      mapRoute = [
        for (final segment in (json['mapRoute'] as List? ?? const []))
          [
            for (final point in segment as List)
              (
                lat: (point[0] as num).toDouble(),
                lng: (point[1] as num).toDouble(),
              ),
          ],
      ],
      route = [
        for (final segment in (json['route'] as List? ?? const []))
          [
            for (final point in segment as List)
              (
                x: (point[0] as num).toDouble(),
                y: (point[1] as num).toDouble(),
              ),
          ],
      ];

  Map<String, Object> toJson() => {
    'date': date.toIso8601String(),
    'meters': meters,
    'duration': duration.inMilliseconds,
    if (kmTimes.isNotEmpty)
      'kmTimes': [for (final time in kmTimes) time.inMilliseconds],
    if (mapRoute.isNotEmpty)
      'mapRoute': [
        for (final segment in mapRoute)
          [
            for (final point in segment) [point.lat, point.lng],
          ],
      ],
    if (route.isNotEmpty)
      'route': [
        for (final segment in route)
          [
            for (final point in segment) [point.x.round(), point.y.round()],
          ],
      ],
  };

  Iterable<({double meters, Duration duration})> get splits sync* {
    var previous = Duration.zero;
    for (final time in kmTimes) {
      yield (meters: 1000, duration: time - previous);
      previous = time;
    }
    final remaining = meters - kmTimes.length * 1000;
    if (remaining >= 20 && (kmTimes.isNotEmpty || meters < 1000)) {
      yield (meters: remaining, duration: duration - previous);
    }
  }
}

List<Duration> crossedKilometers({
  required double previousMeters,
  required double meters,
  required Duration previousTime,
  required Duration time,
}) {
  if (meters <= previousMeters) return const [];
  return [
    for (var km = previousMeters ~/ 1000 + 1; km <= meters ~/ 1000; km++)
      previousTime +
          (time - previousTime) *
              ((km * 1000 - previousMeters) / (meters - previousMeters)),
  ];
}

String km(double meters) =>
    (meters / 1000).toStringAsFixed(2).replaceAll('.', ',');

String clock(Duration duration) {
  String two(int value) => value.toString().padLeft(2, '0');
  final minutes = two(duration.inMinutes % 60);
  final seconds = two(duration.inSeconds % 60);
  return duration.inHours > 0
      ? '${two(duration.inHours)}:$minutes:$seconds'
      : '$minutes:$seconds';
}

String pace(double meters, Duration duration) {
  if (meters < 20 || duration <= Duration.zero) return '— /km';
  final seconds = (duration.inMilliseconds / meters).round();
  return '${seconds ~/ 60}′${(seconds % 60).toString().padLeft(2, '0')}″ /km';
}
