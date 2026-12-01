import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_runmagig/tracker.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  final now = DateTime.utc(2026, 1, 1, 12);

  test(
    'Kilometer time interpolates without counting the whole last GPS step',
    () {
      final checkpoints = crossedKilometers(
        previousMeters: 980,
        meters: 1030,
        previousTime: const Duration(seconds: 294),
        time: const Duration(seconds: 309),
      );
      expect(checkpoints, [const Duration(minutes: 5)]);
    },
  );

  test(
    'Restored run is paused and preserves distance, time, route and splits',
    () {
      final original = RunSummary(
        now,
        1320,
        const Duration(seconds: 420),
        mapRoute: [
          [(lat: 0, lng: 0), (lat: 0, lng: .012)],
        ],
        kmTimes: [const Duration(seconds: 310)],
      );
      final tracker = RunTracker();
      addTearDown(tracker.dispose);
      tracker.restore(RunSummary.fromJson(original.toJson()));
      expect(tracker.active, isTrue);
      expect(tracker.tracking, isFalse);
      expect(tracker.elapsed, original.duration);
      final finished = tracker.finish();
      expect(finished.meters, original.meters);
      expect(finished.mapRoute, original.mapRoute);
      expect(finished.splits.map((split) => split.duration.inSeconds), [
        310,
        110,
      ]);
    },
  );

  Position fix(
    double meters,
    int second, {
    double accuracy = 6,
    bool mocked = false,
  }) => Position(
    longitude: meters / 111195,
    latitude: 0,
    timestamp: now.add(Duration(seconds: second)),
    accuracy: accuracy,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
    isMocked: mocked,
  );

  test('GPS ignores weak, stale, mocked and implausible fixes', () {
    final track = GpsTrack()
      ..add(fix(0, -30), now)
      ..add(fix(0, -3, mocked: true), now)
      ..add(fix(0, -2, accuracy: 70), now);
    expect(track.hasFixAt(now), isFalse);
    track
      ..add(fix(0, 0), now)
      ..add(fix(2, 1), now.add(const Duration(seconds: 1)))
      ..add(fix(300, 2), now.add(const Duration(seconds: 2)))
      ..add(fix(9, 3), now.add(const Duration(seconds: 3)));
    expect(track.meters, closeTo(9, .1));
    expect(track.hasFixAt(now.add(const Duration(seconds: 16))), isFalse);
    track.add(fix(500, 21), now.add(const Duration(seconds: 21)));
    expect(track.meters, closeTo(9, .1));
    expect(track.route, hasLength(2));
  });

  test(
    'Share route removes endpoint areas and retains no geographic anchor',
    () {
      final route = privateRoute([
        [for (var i = 0; i <= 10; i++) fix(i * 100, i)],
      ]);
      expect(route, hasLength(1));
      expect(route.single.first, (x: 0.0, y: 0.0));
      expect(route.single.length, lessThan(9));
      expect(
        privateRoute([
          [fix(0, 0), fix(200, 1), fix(350, 2)],
        ]),
        isEmpty,
      );
    },
  );

  test(
    'Old run summaries remain readable and new route summaries round-trip',
    () {
      final legacy = RunSummary.fromJson({
        'date': now.toIso8601String(),
        'meters': 1200,
        'duration': 360000,
      });
      expect(legacy.route, isEmpty);
      final summary = RunSummary(
        now,
        1200,
        const Duration(minutes: 6),
        route: [
          [(x: 0, y: 0), (x: 30, y: -25)],
        ],
      );
      final restored = RunSummary.fromJson(summary.toJson());
      expect(restored.route, summary.route);
      expect(restored.duration, summary.duration);
    },
  );
}
