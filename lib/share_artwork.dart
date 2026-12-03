import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'route_art.dart';
import 'run_map.dart';
import 'story_card.dart';
import 'tracker.dart';

enum ShareStyle { sticker, photo, card, street }

class ShareArtwork extends StatelessWidget {
  const ShareArtwork({
    super.key,
    required this.run,
    required this.replay,
    required this.style,
    this.photo,
    this.route,
    this.mapTiles,
  });

  final RunSummary run;
  final Animation<double> replay;
  final ShareStyle style;
  final Uint8List? photo;
  final RunRoute? route;
  final StoryMapTiles? mapTiles;

  @override
  Widget build(BuildContext context) {
    final visibleRoute = route ?? run.route;
    if (style == ShareStyle.card || style == ShareStyle.street) {
      return StoryCard(
        run: run,
        replay: replay,
        route: visibleRoute,
        streetMap: style == ShareStyle.street
            ? RunMapCanvas(
                route: run.mapRoute,
                relative: visibleRoute,
                showStreet: true,
                live: false,
                storyTiles: mapTiles,
              )
            : null,
      );
    }
    if (style == ShareStyle.photo && photo != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(photo!, fit: BoxFit.cover, excludeFromSemantics: true),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.transparent,
                  Color(0xc4102019),
                ],
                stops: [0, .37, 1],
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0, .72),
            child: _Sticker(run: run, replay: replay, route: visibleRoute),
          ),
        ],
      );
    }
    return Center(
      child: _Sticker(run: run, replay: replay, route: visibleRoute),
    );
  }
}

class _Sticker extends StatelessWidget {
  const _Sticker({
    required this.run,
    required this.replay,
    required this.route,
  });
  final RunSummary run;
  final Animation<double> replay;
  final RunRoute route;

  @override
  Widget build(BuildContext context) {
    const shadows = [
      Shadow(color: Color(0xcc0c1810), offset: Offset(0, 2), blurRadius: 7),
    ];
    return MediaQuery(
      data: const MediaQueryData(),
      child: DefaultTextStyle(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          shadows: shadows,
        ),
        child: SizedBox(
          width: 256,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Stat('Jarak', '${km(run.meters)} km', size: 41),
              const SizedBox(height: 19),
              Row(
                children: [
                  Expanded(
                    child: _Stat(
                      'Pace rata-rata',
                      pace(run.meters, run.duration),
                    ),
                  ),
                  Expanded(child: _Stat('Durasi', clock(run.duration))),
                ],
              ),
              const SizedBox(height: 19),
              if (route.isNotEmpty)
                SizedBox(
                  width: 232,
                  height: 120,
                  child: AnimatedBuilder(
                    animation: replay,
                    builder: (_, _) => CustomPaint(
                      painter: RouteArt(
                        route: route,
                        color: const Color(0xffff783d),
                        gridColor: Colors.transparent,
                        progress: Curves.easeOutCubic.transform(replay.value),
                        stroke: 3.5,
                        highlight: false,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 11),
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bolt_rounded,
                    size: 29,
                    color: lime,
                    shadows: shadows,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'coTaRun',
                    style: TextStyle(
                      fontSize: 29,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                      height: 1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.size = 21});
  final String label;
  final String value;
  final double size;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          letterSpacing: .45,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        maxLines: 1,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w800,
          height: 1,
          letterSpacing: -.5,
        ),
      ),
    ],
  );
}

class TransparencyGrid extends CustomPainter {
  const TransparencyGrid();

  @override
  void paint(Canvas canvas, Size size) {
    const side = 14.0;
    final paint = Paint();
    for (var row = 0; row * side < size.height; row++) {
      for (var col = 0; col * side < size.width; col++) {
        paint.color = (row + col).isEven
            ? const Color(0xff3e554a)
            : const Color(0xff2d4438);
        canvas.drawRect(
          Rect.fromLTWH(col * side, row * side, side, side),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(TransparencyGrid oldDelegate) => false;
}
