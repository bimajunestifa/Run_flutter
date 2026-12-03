import 'dart:io' show Directory;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_runmagig/dashboard.dart';
import 'package:flutter_runmagig/launch_screen.dart';
import 'package:flutter_runmagig/launch_curtain.dart';
import 'package:flutter_runmagig/leaderboard.dart';
import 'package:flutter_runmagig/onboarding.dart';
import 'package:flutter_runmagig/profile_screen.dart';
import 'package:flutter_runmagig/profile_avatar.dart';
import 'package:flutter_runmagig/profile_photo_crop.dart';
import 'package:flutter_runmagig/profile_trend.dart';
import 'package:flutter_runmagig/runner_profile.dart';
import 'package:flutter_runmagig/runner_assembly.dart';
import 'package:flutter_runmagig/run_details.dart';
import 'package:flutter_runmagig/run_map.dart';
import 'package:flutter_runmagig/share_artwork.dart';
import 'package:flutter_runmagig/share_editor.dart';
import 'package:flutter_runmagig/share_export.dart';
import 'package:flutter_runmagig/tracker.dart';
import 'package:flutter_runmagig/tracker_screen.dart';
import 'package:flutter_runmagig/training_stats.dart';

void main() {
  testWidgets('Photo crop saves the adjusted framing and shows it on Beranda', (
    tester,
  ) async {
    final photo = await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..drawRect(
          const Rect.fromLTWH(0, 0, 120, 60),
          Paint()..color = Colors.blue,
        );
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 60, 60),
        Paint()..color = Colors.red,
      );
      final picture = recorder.endRecording();
      try {
        return await picture.toImage(120, 60);
      } finally {
        picture.dispose();
      }
    });
    addTearDown(photo!.dispose);

    Uint8List? cropped;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              cropped = await Navigator.of(context).push<Uint8List>(
                MaterialPageRoute(
                  builder: (_) => ProfilePhotoCrop(image: photo),
                ),
              );
            },
            child: const Text('Atur'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Atur'));
    await tester.pumpAndSettle();
    tester.widget<Slider>(find.byType(Slider)).onChanged!(2);
    await tester.pumpAndSettle();
    final preview = find.descendant(
      of: find.byType(ProfilePhotoCrop),
      matching: find.byType(ClipOval),
    );
    await tester.timedDrag(
      preview,
      const Offset(140, 0),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gunakan foto'));
    for (var attempt = 0; attempt < 40 && cropped == null; attempt++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
    }
    expect(cropped, isNotNull);
    await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(cropped!);
      final image = (await codec.getNextFrame()).image;
      try {
        expect(image.width, 384);
        expect(image.height, 384);
        final pixels = (await image.toByteData())!;
        final center = (192 * 384 + 192) * 4;
        expect(
          pixels.getUint8(center),
          greaterThan(pixels.getUint8(center + 2)),
        );
      } finally {
        image.dispose();
        codec.dispose();
      }
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Dashboard(
            runs: const [],
            profile: RunnerProfile(photo: cropped),
            onRun: () {},
            onProfile: () {},
          ),
        ),
      ),
    );
    expect(
      tester.widget<ProfileAvatar>(find.byType(ProfileAvatar)).photo,
      cropped,
    );
  });

  test(
    'Profile photo survives serialization and legacy profiles still load',
    () {
      final photo = Uint8List.fromList([1, 2, 3]);
      final profile = RunnerProfile(name: 'Dara', weeklyKm: 18, photo: photo);
      final restored = RunnerProfile.fromJson(profile.toJson());
      expect(restored.photo, orderedEquals(photo));
      expect(restored.name, 'Dara');
      expect(restored.weeklyKm, 18);
      expect(RunnerProfile.fromJson({'name': 'Dara'}).photo, isNull);
      expect(RunnerProfile.fromJson({'photo': 'invalid!'}).photo, isNull);
    },
  );

  TestWidgetsFlutterBinding.ensureInitialized();
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUp(() {
    messenger.setMockMethodCallHandler(pathProvider, (call) async {
      return call.method == 'getApplicationCacheDirectory'
          ? Directory.systemTemp.path
          : null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));

  testWidgets(
    'Dashboard is painted beneath the fading opening at every frame',
    (tester) async {
      const boundaryKey = ValueKey('launch-transition');
      const dashboard = ColoredBox(
        color: Color(0xfffcf9f2),
        child: Text('Dashboard uji'),
      );
      const intro = ColoredBox(color: Color(0xffd5eadf));
      Widget screen(bool visible) => MaterialApp(
        home: RepaintBoundary(
          key: boundaryKey,
          child: LaunchCurtain(
            visible: visible,
            content: dashboard,
            curtain: intro,
          ),
        ),
      );
      await tester.pumpWidget(screen(true));
      expect(find.text('Dashboard uji'), findsOneWidget);
      await tester.pumpWidget(screen(false));
    await tester.pump();
      await tester.pump(const Duration(milliseconds: 105));
      final fade = tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
      expect(fade.opacity, 0);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(boundaryKey),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final pixel = (await image.toByteData())!;
        expect(pixel.getUint8(0), inInclusiveRange(215, 251));
          expect(pixel.getUint8(3), 255);
        } finally {
          image.dispose();
        }
      });
      await tester.pumpAndSettle();
      expect(find.byType(AnimatedOpacity), findsNothing);
      expect(find.text('Dashboard uji'), findsOneWidget);
    },
  );

  testWidgets('Profile graph changes week, metric and range', (tester) async {
    final stats = TrainingStats([
      RunSummary(DateTime(2026, 12, 1), 4000, const Duration(minutes: 25)),
      RunSummary(DateTime(2026, 11, 27), 2500, const Duration(minutes: 16)),
    ], DateTime(2026, 12, 1));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProfileTrend(stats: stats)),
      ),
    );
    expect(find.textContaining('4,00 km'), findsOneWidget);
    await tester.tap(find.byTooltip('Minggu sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2,50 km'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Durasi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('16:00'), findsOneWidget);
    await tester.tap(find.byTooltip('Ubah rentang grafik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('24 minggu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('25:00'), findsOneWidget);
  });

  testWidgets('Ten meter route appears by default and can be hidden', (
    tester,
  ) async {
    final run = RunSummary(
      DateTime(2026, 12, 1),
      10,
      const Duration(seconds: 36),
      mapRoute: [
        [(lat: -6.17, lng: 106.82), (lat: -6.17003, lng: 106.820085)],
      ],
    );
    await tester.pumpWidget(MaterialApp(home: ShareEditor(run: run)));
    ShareArtwork artwork() => tester.widget(find.byType(ShareArtwork));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transparan'));
    await tester.pumpAndSettle();
    expect(find.text('0,01 km'), findsOneWidget);
    expect(artwork().route!.single, hasLength(2));
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find
          .ancestor(
            of: find.byType(ShareArtwork),
            matching: find.byType(RepaintBoundary),
          )
          .first,
    );
    await tester.runAsync(() async {
      final png = await renderStoryPng(boundary);
      final codec = await ui.instantiateImageCodec(png);
      final image = (await codec.getNextFrame()).image;
      try {
        expect(
          _hasOrangeRoute((await image.toByteData())!, image.width),
          isTrue,
        );
      } finally {
        image.dispose();
        codec.dispose();
      }
    });
    await tester.ensureVisible(find.text('Sembunyikan jalur'));
    await tester.tap(find.text('Sembunyikan jalur'));
    await tester.pumpAndSettle();
    expect(artwork().route, isEmpty);
    await tester.tap(find.text('Tampilkan jalur'));
    await tester.pumpAndSettle();
    expect(artwork().route!.single, hasLength(2));
  });

  testWidgets('Share preview uses the complete GPS route and recorded splits', (
    tester,
  ) async {
    final run = RunSummary(
      DateTime(2026, 12, 1),
      2630,
      const Duration(minutes: 12, seconds: 56),
      route: [
        [(x: 0, y: 0), (x: 40, y: -18)],
      ],
      mapRoute: [
        [
          (lat: -6.17, lng: 106.82),
          (lat: -6.171, lng: 106.821),
          (lat: -6.172, lng: 106.82),
        ],
        [(lat: -6.173, lng: 106.82), (lat: -6.174, lng: 106.821)],
      ],
      kmTimes: [Duration(seconds: 237), Duration(seconds: 572)],
    );
    await tester.pumpWidget(MaterialApp(home: ShareEditor(run: run)));
    await tester.pumpAndSettle();
    RunRoute? displayedRoute() =>
        tester.widget<ShareArtwork>(find.byType(ShareArtwork)).route;

    expect(
      tester.widget<ShareArtwork>(find.byType(ShareArtwork)).style,
      ShareStyle.street,
    );
    final map = tester.widget<RunMapCanvas>(find.byType(RunMapCanvas));
    expect(map.showStreet, isTrue);
    expect(map.route, run.mapRoute);
    expect(map.storyTiles!.ready, isFalse);
    expect(displayedRoute(), GpsTrack.restored(run).route);
    expect(find.text('Peta jalan'), findsOneWidget);
    expect(find.text('03:57'), findsOneWidget);
    expect(find.text('0,63 km terakhir'), findsOneWidget);
    await tester.tap(find.text('Transparan'));
    await tester.pumpAndSettle();
    expect(find.text('Split kilometer'), findsNothing);
    expect(find.text('2,63 km'), findsOneWidget);
    expect(find.text('coTaRun'), findsOneWidget);
    await tester.tap(find.text('Kartu'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Samarkan ujung rute'));
    await tester.tap(find.text('Samarkan ujung rute'));
    await tester.pumpAndSettle();
    expect(displayedRoute(), run.route);
  });

  testWidgets('Run map fills the screen between fixed recording controls', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    final tracker = RunTracker();
    addTearDown(tracker.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TrackerScreen(
            tracker: tracker,
            onSave: (_) {},
            onDiscard: (_) {},
            onVoiceChanged: (_) {},
            mapVisible: true,
          ),
          bottomNavigationBar: const SizedBox(height: 72),
        ),
      ),
    );
    final map = tester.getRect(find.byType(FlutterMap));
    expect(map.width, 360);
    expect(map.top, 0);
    expect(map.height, greaterThan(560));
    expect(
      map.contains(tester.getCenter(find.text('GPS belum aktif'))),
      isTrue,
    );
    expect(find.byTooltip('Perbesar peta'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Mulai lari')).dy,
      greaterThan(map.bottom),
    );
    expect(find.text('Pace rata-rata'), findsOneWidget);
  });

  testWidgets('A GPS fix opens real street tiles by default', (tester) async {
    Widget preview(MapRoute route) => MaterialApp(
      home: Scaffold(
        body: RunMapPreview(route: route, relative: const [], isLive: true),
      ),
    );
    await tester.pumpWidget(preview(const []));
    expect(find.text('Menunggu GPS untuk membuka peta'), findsOneWidget);
    expect(find.byType(FlutterMap), findsNothing);

    await tester.pumpWidget(
      preview(const [
        [(lat: -6.1754, lng: 106.8272), (lat: -6.1756, lng: 106.8275)],
      ]),
    );
    final layer = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(layer.urlTemplate, 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');
    expect(find.byType(PolylineLayer), findsOneWidget);
    expect(find.text('© OpenStreetMap'), findsOneWidget);

    await tester.tap(find.text('Jejak saja'));
    await tester.pump();
    expect(find.byType(FlutterMap), findsNothing);
    expect(find.text('Buka peta'), findsOneWidget);
  });

  testWidgets('Dashboard shows a real weekly distance and the chosen target', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    var openedProfile = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Dashboard(
            runs: [
              RunSummary(DateTime.now(), 2500, const Duration(minutes: 13)),
            ],
            profile: const RunnerProfile(name: 'Dara', weeklyKm: 18),
            onRun: () {},
            onProfile: () => openedProfile = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Halo, Dara'), findsOneWidget);
    expect(find.text('1 lari · target 18 km'), findsOneWidget);
    expect(find.text('2,50 km'), findsWidgets);
    await tester.tap(find.byTooltip('Buka profil'));
    expect(openedProfile, isTrue);
  });

  testWidgets('Opening assembles the symbol and holds a clean final frame', (
    tester,
  ) async {
    var ready = false;
    await tester.pumpWidget(
      MaterialApp(home: LaunchScreen(onReady: () => ready = true)),
    );
    expect(ready, isFalse);
    await tester.pump();
    await tester.pump();
    final mark = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is RunnerAssembly,
    );
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.ancestor(of: mark, matching: find.byType(RepaintBoundary)).first,
    );
    Future<ByteData> frame() async {
      final image = await boundary.toImage();
      try {
        return (await image.toByteData())!;
      } finally {
        image.dispose();
      }
    }

    expect(find.text('RUN'), findsNothing);
    expect(find.text('coTaRun'), findsNothing);
    await tester.pump(const Duration(milliseconds: 460));
    final assembling = (await tester.runAsync(frame))!;
    expect(ready, isFalse);
    await tester.pump(const Duration(milliseconds: 690));
    final assembled = (await tester.runAsync(frame))!;
    expect(
      assembled.buffer.asUint8List(),
      isNot(equals(assembling.buffer.asUint8List())),
    );
    for (final (x, y) in [(5, 124), (130, 5), (130, 240), (254, 124)]) {
      expect(assembled.getUint8((y * 260 + x) * 4 + 3), 0);
    }
    expect(ready, isFalse);
    await tester.pumpAndSettle();
    expect(ready, isTrue);
  });

  testWidgets('Opening waits while the app is covered and animates on resume', (
    tester,
  ) async {
    final binding = tester.binding;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    addTearDown(
      () => binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    var ready = false;
    await tester.pumpWidget(
      MaterialApp(home: LaunchScreen(onReady: () => ready = true)),
    );
    await tester.pump(const Duration(seconds: 4));
    expect(ready, isFalse);
    final graphic = tester.widget<CustomPaint>(
      find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is RunnerAssembly,
      ),
    );
    final motion = (graphic.painter! as RunnerAssembly).motion;
    expect(motion.value, 0);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(motion.value, greaterThan(0));
    expect(ready, isFalse);
    await tester.pumpAndSettle();
    expect(ready, isTrue);
  });

  testWidgets('Share tap opens a preview and exports a transparent PNG', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.reset);
    final run = RunSummary(
      DateTime(2026, 12, 1),
      2000,
      const Duration(minutes: 12),
      route: [
        [(x: 0, y: 0), (x: 40, y: -18)],
      ],
    );
    await tester.pumpWidget(MaterialApp(home: RunDetails(run: run)));
    expect(find.text('2,00 km'), findsOneWidget);
    expect(find.text('12:00'), findsOneWidget);
    await tester.tap(find.text('Bagikan lari'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    expect(find.byType(SlideTransition), findsWidgets);
    await tester.pumpAndSettle();
    expect(find.text('Pratinjau berbagi'), findsOneWidget);
    expect(find.text('Bagikan'), findsOneWidget);
    expect(find.text('Simpan PNG'), findsOneWidget);
    expect(find.text('Putar jejak'), findsOneWidget);
    await tester.tap(find.text('Putar jejak'));
    await tester.pumpAndSettle();

    final boundaryFinder = find
        .ancestor(
          of: find.byType(ShareArtwork),
          matching: find.byType(RepaintBoundary),
        )
        .first;
    final boundary = tester.renderObject<RenderRepaintBoundary>(boundaryFinder);
    const gallery = MethodChannel('gal');
    final messenger = tester.binding.defaultBinaryMessenger;
    Uint8List? savedPng;
    messenger.setMockMethodCallHandler(gallery, (call) async {
      if (call.method == 'putImageBytes') {
        expect(call.arguments['name'], startsWith('cotarun-transparan-'));
        savedPng = call.arguments['bytes'] as Uint8List;
        return null;
      }
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(gallery, null));
    await tester.runAsync(() async {
      final png = await renderStoryPng(boundary);
      await saveStoryPng(png, transparent: true);
      expect(savedPng, orderedEquals(png));
      final codec = await ui.instantiateImageCodec(savedPng!);
      final image = (await codec.getNextFrame()).image;
      try {
        expect(image.width, 1080);
        expect(image.height, 1920);
        final rgba = (await image.toByteData())!;
        expect(rgba.getUint8(3), 0);
        expect(_hasOrangeRoute(rgba, image.width), isTrue);
      } finally {
        image.dispose();
        codec.dispose();
      }
    });
    await tester.tap(find.text('Kartu'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ShareArtwork>(find.byType(ShareArtwork)).style,
      ShareStyle.card,
    );
  });

  testWidgets('Profile edits the runner name and validates the weekly goal', (
    tester,
  ) async {
    RunnerProfile? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileScreen(
            profile: const RunnerProfile(),
            runs: const [],
            onSave: (profile) => saved = profile,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit profil & target'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Dara');
    await tester.enterText(find.byType(TextFormField).last, '0');
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(find.text('Masukkan 1–300 km.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, '18');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(saved?.name, 'Dara');
    expect(saved?.weeklyKm, 18);
  });

  testWidgets('Onboarding advances through three slides on a phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.reset);
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(home: Onboarding(onDone: () => finished = true)),
    );

    expect(find.text('Setiap langkah\nberarti.'), findsOneWidget);
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Dari sekitar ke\nseluruh dunia.'), findsOneWidget);
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Rute lari,\nruang pribadi.'), findsOneWidget);
    await tester.tap(find.text('Mulai'));
    expect(finished, isTrue);
  });

  testWidgets('Onboarding can be skipped', (tester) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(home: Onboarding(onDone: () => finished = true)),
    );
    await tester.tap(find.text('Lewati'));
    expect(finished, isTrue);
  });

  testWidgets('Leaderboard ranks actual activities by distance and pace', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Leaderboard(
            runs: [
              RunSummary(
                DateTime(2026, 12, 1),
                2100,
                const Duration(minutes: 15),
              ),
              RunSummary(
                DateTime(2026, 12, 2),
                1000,
                const Duration(minutes: 5),
              ),
              RunSummary(
                DateTime(2026, 12, 3),
                800,
                const Duration(minutes: 3),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('2,10 km'), findsOneWidget);
    await tester.tap(find.text('Pace tercepat'));
    await tester.pumpAndSettle();
    expect(find.text('5′00″ /km'), findsOneWidget);
    expect(find.text('3′45″ /km'), findsNothing);
  });
}

bool _hasOrangeRoute(ByteData rgba, int width) {
  final height = rgba.lengthInBytes ~/ (width * 4);
  for (var y = 0; y < height; y += 4) {
    for (var x = 120; x < 960; x += 4) {
      final i = (y * width + x) * 4;
      if (rgba.getUint8(i) > 235 &&
          rgba.getUint8(i + 1) < 155 &&
          rgba.getUint8(i + 2) < 95 &&
          rgba.getUint8(i + 3) > 220) {
        return true;
      }
    }
  }
  return false;
}
