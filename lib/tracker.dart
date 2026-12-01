import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'run_metrics.dart';
import 'voice_coach.dart';

export 'run_metrics.dart';

bool get recordsWithScreenLocked =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

double _distance(Position a, Position b) => Geolocator.distanceBetween(
  a.latitude,
  a.longitude,
  b.latitude,
  b.longitude,
);

RunRoute _project(List<List<Position>> segments) {
  final first = segments.first.first;
  final longitudeScale = 111195 * math.cos(first.latitude * math.pi / 180);
  return [
    for (final segment in segments)
      [
        for (final point in segment)
          (
            x:
                ((point.longitude - first.longitude + 540) % 360 - 180) *
                longitudeScale,
            y: (first.latitude - point.latitude) * 111195,
          ),
      ],
  ];
}

/// Keeps metric totals while removing the geographic anchor and hiding points
/// within 200 meters of either endpoint, including later revisits.
RunRoute privateRoute(List<List<Position>> segments) {
  final nonEmpty = segments.where((segment) => segment.isNotEmpty).toList();
  if (nonEmpty.isEmpty) return [];
  final start = nonEmpty.first.first;
  final end = nonEmpty.last.last;
  final visible = <List<Position>>[];
  for (final segment in nonEmpty) {
    var part = <Position>[];
    for (final point in segment) {
      final fromStart = _distance(start, point);
      final fromEnd = _distance(end, point);
      if (fromStart < 200 || fromEnd < 200) {
        if (part.length > 1) visible.add(part);
        part = <Position>[];
        continue;
      }
      if (part.isNotEmpty) {
        final previous = part.last;
        final limit = 400 + _distance(previous, point);
        if (_distance(start, previous) + fromStart <= limit ||
            _distance(end, previous) + fromEnd <= limit) {
          if (part.length > 1) visible.add(part);
          part = <Position>[];
        }
      }
      part.add(point);
    }
    if (part.length > 1) visible.add(part);
  }
  if (visible.isEmpty) return [];
  return _project(visible);
}

class GpsTrack {
  GpsTrack();

  GpsTrack.restored(RunSummary run) : meters = run.meters {
    for (final segment in run.mapRoute) {
      if (segment.isEmpty) continue;
      _segments.add([
        for (final point in segment)
          Position(
            latitude: point.lat,
            longitude: point.lng,
            timestamp: run.date,
            accuracy: 0,
            altitude: 0,
            altitudeAccuracy: 0,
            heading: 0,
            headingAccuracy: 0,
            speed: 0,
            speedAccuracy: 0,
          ),
      ]);
    }
  }

  final _segments = <List<Position>>[];
  Position? _latestFix;
  Position? _anchor;
  double meters = 0;
  double? accuracy;

  bool hasFixAt(DateTime now) {
    final fix = _latestFix;
    return fix != null &&
        now.difference(fix.timestamp) <= const Duration(seconds: 12);
  }

  RunRoute get route {
    final segments = _segments.where((segment) => segment.isNotEmpty).toList();
    return segments.isEmpty ? [] : _project(segments);
  }

  void split() {
    _anchor = null;
    _latestFix = null;
    accuracy = null;
  }

  void add(Position point, DateTime now) {
    final age = now.difference(point.timestamp);
    if (point.isMocked ||
        age > const Duration(seconds: 12) ||
        age < const Duration(seconds: -3) ||
        !point.latitude.isFinite ||
        !point.longitude.isFinite ||
        !point.accuracy.isFinite ||
        point.accuracy <= 0) {
      return;
    }
    if (_latestFix case final latest?
        when !point.timestamp.isAfter(latest.timestamp)) {
      return;
    }

    accuracy = point.accuracy;
    if (point.accuracy > (_anchor == null ? 22 : 30)) return;
    final previous = _anchor;
    final lastFix = _latestFix;
    if (previous == null ||
        lastFix == null ||
        point.timestamp.difference(lastFix.timestamp) >
            const Duration(seconds: 15)) {
      _segments.add([point]);
      _anchor = point;
      _latestFix = point;
      return;
    }

    final seconds =
        point.timestamp.difference(previous.timestamp).inMilliseconds / 1000;
    final delta = _distance(previous, point);
    if (seconds <= 0 || delta / seconds > 12) return;
    _latestFix = point;
    // Small movements inside the uncertainty of the fix can be GPS drift.
    final minStep = math.max(4.0, (point.accuracy + previous.accuracy) * .28);
    if (delta < minStep) return;
    meters += delta;
    _segments.last.add(point);
    _anchor = point;
  }

  RunRoute get shareRoute => privateRoute(_segments);

  MapRoute get mapRoute => [
    for (final segment in _segments)
      [
        for (final point in segment)
          (lat: point.latitude, lng: point.longitude),
      ],
  ];
}

class RunTracker extends ChangeNotifier {
  final voice = VoiceCoach();
  ValueChanged<RunSummary>? onCheckpoint;
  final _clock = Stopwatch();
  var _track = GpsTrack();
  StreamSubscription<Position>? _location;
  Timer? _refresh;
  DateTime? _startedAt;
  bool _disposed = false;
  int _streamGeneration = 0;
  bool _tracking = false;
  RunRoute _route = const [];
  MapRoute _mapRoute = const [];
  Duration _baseElapsed = Duration.zero;
  Duration _previousTime = Duration.zero;
  final _kmTimes = <Duration>[];
  DateTime? _lastCheckpoint;

  bool starting = false;
  String? error;
  VoidCallback? settingsAction;

  RunRoute get route => _route;
  MapRoute get mapRoute => _mapRoute;
  List<Duration> get kmTimes => List.unmodifiable(_kmTimes);
  double get meters => _track.meters;
  double? get accuracy => _track.accuracy;
  Duration get elapsed => _baseElapsed + _clock.elapsed;
  bool get active => _startedAt != null;
  bool get tracking => _tracking;
  bool get hasFix => tracking && _track.hasFixAt(DateTime.now());

  void restore(RunSummary run) {
    _startedAt = run.date;
    _track = GpsTrack.restored(run);
    _route = _track.route;
    _mapRoute = _track.mapRoute;
    _kmTimes.addAll(run.kmTimes);
    _baseElapsed = run.duration;
    _previousTime = elapsed;
    notifyListeners();
  }

  RunSummary _snapshot({bool forSharing = false}) => RunSummary(
    _startedAt!,
    meters,
    elapsed,
    route: forSharing ? _track.shareRoute : const [],
    mapRoute: _mapRoute,
    kmTimes: kmTimes,
  );

  void checkpoint() {
    if (!active) return;
    _lastCheckpoint = DateTime.now();
    onCheckpoint?.call(_snapshot());
  }

  Future<void> start() async {
    if (starting || active) return;
    starting = true;
    error = null;
    settingsAction = null;
    notifyListeners();
    try {
      if (!kIsWeb && !await Geolocator.isLocationServiceEnabled()) {
        error = 'Aktifkan layanan lokasi untuk merekam lari.';
        settingsAction = Geolocator.openLocationSettings;
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        error = 'Izinkan akses lokasi agar jarak dan pace bisa dihitung.';
        if (!kIsWeb && permission == LocationPermission.deniedForever) {
          settingsAction = Geolocator.openAppSettings;
        }
        return;
      }
      if (_disposed) return;
      _startedAt = DateTime.now();
      resume();
    } catch (_) {
      error = 'GPS tidak dapat diakses. Periksa izin lokasi lalu coba lagi.';
    } finally {
      starting = false;
      if (!_disposed) notifyListeners();
    }
  }

  LocationSettings get _settings => recordsWithScreenLocked
      ? AndroidSettings(
          accuracy: LocationAccuracy.best,
          intervalDuration: const Duration(seconds: 1),
          maxUpdateAge: Duration.zero,
          foregroundNotificationConfig: const ForegroundNotificationConfig(
            notificationTitle: 'coTaRun sedang merekam',
            notificationText:
                'Buka coTaRun untuk menjeda atau menyelesaikan lari.',
            notificationChannelName: 'Perekaman lari',
            notificationIcon: AndroidResource(
              name: 'cotarun_icon',
              defType: 'drawable',
            ),
            enableWakeLock: true,
            setOngoing: true,
          ),
        )
      : const LocationSettings(accuracy: LocationAccuracy.best);

  void resume() {
    if (!active || tracking) return;
    error = null;
    settingsAction = null;
    _track.split();
    _previousTime = elapsed;
    _tracking = true;
    final generation = ++_streamGeneration;
    try {
      _location = Geolocator.getPositionStream(locationSettings: _settings)
          .listen(
            (point) {
              if (generation != _streamGeneration || !tracking) return;
              final now = DateTime.now();
              final previousMeters = meters;
              final previousFix = hasFix;
              _track.add(point, now);
              if (_track.hasFixAt(now)) {
                if (!_clock.isRunning) _clock.start();
                if (!previousFix || previousMeters != meters) {
                  _route = _track.route;
                  _mapRoute = _track.mapRoute;
                  final splits = crossedKilometers(
                    previousMeters: previousMeters,
                    meters: meters,
                    previousTime: _previousTime,
                    time: elapsed,
                  );
                  _kmTimes.addAll(splits);
                  _previousTime = elapsed;
                  if (splits.isNotEmpty) {
                    final index = _kmTimes.length;
                    final previous = index > 1
                        ? _kmTimes[index - 2]
                        : Duration.zero;
                    unawaited(voice.announce(index, _kmTimes.last - previous));
                    checkpoint();
                  }
                }
                if (_lastCheckpoint == null) checkpoint();
              }
              notifyListeners();
            },
            onError: (Object _) => _trackError(generation),
            onDone: () => _trackError(generation),
          );
      _refresh = Timer.periodic(const Duration(seconds: 1), (_) {
        final last = _lastCheckpoint;
        if (last != null && DateTime.now().difference(last).inSeconds >= 5) {
          checkpoint();
        }
        notifyListeners();
      });
    } catch (_) {
      _trackError(generation);
      return;
    }
    notifyListeners();
  }

  void _trackError(int generation) {
    if (generation != _streamGeneration) return;
    error = 'Sinyal GPS terputus. Periksa lokasi lalu lanjutkan lagi.';
    pause();
  }

  void pause() {
    _tracking = false;
    _clock.stop();
    _refresh?.cancel();
    ++_streamGeneration;
    unawaited(_location?.cancel());
    _location = null;
    unawaited(voice.stop());
    checkpoint();
    notifyListeners();
  }

  RunSummary finish() {
    pause();
    final summary = _snapshot(forSharing: true);
    _startedAt = null;
    _clock.reset();
    _track = GpsTrack();
    _route = const [];
    _mapRoute = const [];
    _kmTimes.clear();
    _lastCheckpoint = null;
    _baseElapsed = Duration.zero;
    error = null;
    notifyListeners();
    return summary;
  }

  @override
  void dispose() {
    _disposed = true;
    ++_streamGeneration;
    _refresh?.cancel();
    unawaited(_location?.cancel());
    unawaited(voice.stop());
    super.dispose();
  }
}
