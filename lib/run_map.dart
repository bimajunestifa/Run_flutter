import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_theme.dart';
import 'route_art.dart';
import 'run_metrics.dart';

/// Tracks the tiles painted by the fixed street map in a share preview.
class StoryMapTiles {
  final _tiles = <TileCoordinates, TileImage>{};

  bool get ready =>
      _tiles.isNotEmpty &&
      _tiles.values.every((tile) => tile.readyToDisplay && !tile.loadError);

  Widget track(BuildContext context, Widget child, TileImage tile) {
    _tiles[tile.coordinates] = tile;
    return child;
  }

  void reset() => _tiles.clear();
}

class RunMapPreview extends StatefulWidget {
  const RunMapPreview({
    super.key,
    required this.route,
    required this.relative,
    this.isLive = false,
    this.enabled = true,
    this.height = 220,
  });

  final MapRoute route;
  final RunRoute relative;
  final bool isLive;
  final bool enabled;
  final double height;

  @override
  State<RunMapPreview> createState() => _RunMapPreviewState();
}

class _RunMapPreviewState extends State<RunMapPreview> {
  bool _streetMap = true;

  @override
  Widget build(BuildContext context) {
    final hasCoordinates = widget.route.any((segment) => segment.isNotEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasCoordinates && widget.enabled)
          Row(
            children: [
              Expanded(
                child: Text(
                  _streetMap ? 'Peta jalan' : 'Jejak GPS',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _streetMap = !_streetMap),
                icon: Icon(
                  _streetMap ? Icons.route_rounded : Icons.map_outlined,
                ),
                label: Text(_streetMap ? 'Jejak saja' : 'Buka peta'),
              ),
            ],
          ),
        SizedBox(
          height: widget.height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: RunMapCanvas(
              route: widget.route,
              relative: widget.relative,
              showStreet: _streetMap && hasCoordinates && widget.enabled,
              live: widget.isLive,
            ),
          ),
        ),
      ],
    );
  }
}

class RunMapCanvas extends StatelessWidget {
  const RunMapCanvas({
    super.key,
    required this.route,
    required this.relative,
    required this.showStreet,
    required this.live,
    this.storyTiles,
  });

  final MapRoute route;
  final RunRoute relative;
  final bool showStreet;
  final bool live;
  final StoryMapTiles? storyTiles;

  @override
  Widget build(BuildContext context) {
    if (showStreet) {
      return _StreetMap(route: route, live: live, storyTiles: storyTiles);
    }
    return ColoredBox(
      color: const Color(0xffe8edd9),
      child: CustomPaint(
        painter: RouteArt(
          route: relative,
          color: const Color(0xffd65523),
          gridColor: relative.isEmpty
              ? const Color(0xffd5dfc3)
              : Colors.transparent,
        ),
        child: relative.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Menunggu GPS untuk membuka peta',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted),
                  ),
                ),
              )
            : const SizedBox.expand(),
      ),
    );
  }
}

class _StreetMap extends StatefulWidget {
  const _StreetMap({required this.route, required this.live, this.storyTiles});
  final MapRoute route;
  final bool live;
  final StoryMapTiles? storyTiles;

  @override
  State<_StreetMap> createState() => _StreetMapState();
}

class _StreetMapState extends State<_StreetMap> {
  final _controller = MapController();
  NetworkTileProvider _provider = _newProvider();

  static NetworkTileProvider _newProvider() => NetworkTileProvider(
    headers: kIsWeb
        ? {}
        : {
            'User-Agent':
                'coTaRun/1.0 (Android or iOS; com.example.flutter_runmagig)',
          },
  );
  bool _ready = false;
  bool _following = true;
  bool _tileFailed = false;
  int _tileRevision = 0;

  LatLng _point(MapPoint point) =>
      LatLng(point.lat.clamp(-85.0, 85.0), point.lng);
  MapPoint? _latest(MapRoute route) => route.isEmpty ? null : route.last.last;
  static const _overview = LatLng(-2.5489, 118.0149);

  void _center() {
    final latest = _latest(widget.route);
    if (!_ready || latest == null) return;
    _controller.move(
      _point(latest),
      _controller.camera.zoom < 12 ? 16 : _controller.camera.zoom,
    );
  }

  void _zoom(double delta) {
    if (!_ready) return;
    final camera = _controller.camera;
    _controller.move(camera.center, (camera.zoom + delta).clamp(3.0, 19.0));
  }

  @override
  void didUpdateWidget(covariant _StreetMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.live &&
        _latest(oldWidget.route) == null &&
        _latest(widget.route) != null) {
      _following = true;
    }
    if (widget.live &&
        _following &&
        _latest(widget.route) != _latest(oldWidget.route)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _following) _center();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tileRevision = _tileRevision;
    final segments = widget.route
        .map((segment) => segment.map(_point).toList())
        .toList();
    final points = segments.expand((segment) => segment).toList();
    return Stack(
      children: [
        FlutterMap(
          mapController: _controller,
          options: MapOptions(
            initialCenter: points.isEmpty ? _overview : points.last,
            initialZoom: points.isEmpty ? 5 : 16,
            initialCameraFit: !widget.live && points.length > 1
                ? CameraFit.coordinates(
                    coordinates: points,
                    padding: const EdgeInsets.all(31),
                    maxZoom: 17,
                  )
                : null,
            minZoom: 3,
            maxZoom: 19,
            interactionOptions: InteractionOptions(
              flags: widget.storyTiles == null
                  ? InteractiveFlag.all
                  : InteractiveFlag.none,
            ),
            backgroundColor: const Color(0xffe8edd9),
            onMapReady: () => _ready = true,
            onPositionChanged: (_, gesture) {
              if (gesture && _following) _following = false;
            },
          ),
          children: [
            TileLayer(
              key: ValueKey(tileRevision),
              urlTemplate: const String.fromEnvironment(
                'COTARUN_TILE_URL',
                defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              ),
              tileProvider: _provider,
              tileBuilder: widget.storyTiles?.track,
              tileDisplay: widget.storyTiles == null
                  ? const TileDisplay.fadeIn()
                  : const TileDisplay.instantaneous(),
              userAgentPackageName: 'com.example.flutter_runmagig',
              panBuffer: 0,
              maxNativeZoom: 19,
              errorTileCallback: (tile, error, trace) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted &&
                      !_tileFailed &&
                      tileRevision == _tileRevision) {
                    setState(() => _tileFailed = true);
                  }
                });
                WidgetsBinding.instance.ensureVisualUpdate();
              },
            ),
            PolylineLayer(
              polylines: [
                for (final segment in segments)
                  if (segment.length > 1)
                    Polyline(
                      points: segment,
                      color: const Color(0xfff26727),
                      strokeWidth: 5,
                      borderColor: const Color(0xff472219),
                      borderStrokeWidth: 2,
                    ),
              ],
            ),
            MarkerLayer(
              markers: [
                if (points.length > 1)
                  Marker(
                    point: points.first,
                    width: 19,
                    height: 19,
                    child: const Icon(
                      Icons.trip_origin_rounded,
                      size: 18,
                      color: Color(0xff214d39),
                    ),
                  ),
                if (points.isNotEmpty)
                  Marker(
                    point: points.last,
                    width: 20,
                    height: 20,
                    child: const Icon(
                      Icons.my_location_rounded,
                      size: 20,
                      color: Color(0xffae3916),
                    ),
                  ),
              ],
            ),
          ],
        ),
        Positioned(
          right: 5,
          bottom: 3,
          child: Material(
            color: Colors.white.withValues(alpha: .92),
            child: InkWell(
              onTap: () =>
                  launchUrl(Uri.https('www.openstreetmap.org', '/copyright')),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                child: Text(
                  '© OpenStreetMap',
                  style: TextStyle(color: ink, fontSize: 11),
                ),
              ),
            ),
          ),
        ),
        if (_tileFailed)
          Positioned(
            left: 6,
            top: widget.live ? 72 : 6,
            right: 6,
            child: Material(
              color: paper,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                child: Row(
                  children: [
                    const Expanded(child: Text('Peta belum lengkap')),
                    TextButton(
                      onPressed: () => setState(() {
                        _tileFailed = false;
                        _tileRevision++;
                        widget.storyTiles?.reset();
                        _provider = _newProvider();
                      }),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (widget.live)
          Positioned(
            right: 8,
            bottom: 34,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (points.isNotEmpty)
                  IconButton.filledTonal(
                    tooltip: 'Ikuti posisi',
                    icon: const Icon(Icons.my_location_rounded),
                    onPressed: () {
                      _following = true;
                      _center();
                    },
                  ),
                IconButton.filledTonal(
                  tooltip: 'Perbesar peta',
                  onPressed: () => _zoom(1),
                  icon: const Icon(Icons.add_rounded),
                ),
                IconButton.filledTonal(
                  tooltip: 'Perkecil peta',
                  onPressed: () => _zoom(-1),
                  icon: const Icon(Icons.remove_rounded),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
