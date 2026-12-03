import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

class ProfilePhotoCrop extends StatefulWidget {
  const ProfilePhotoCrop({super.key, required this.image});

  final ui.Image image;

  @override
  State<ProfilePhotoCrop> createState() => _ProfilePhotoCropState();
}

class _ProfilePhotoCropState extends State<ProfilePhotoCrop> {
  static const _maxZoom = 6.0;
  static const _outputSize = 384;

  late Offset _center = Offset(widget.image.width / 2, widget.image.height / 2);
  double _zoom = 1;
  late double _startZoom;
  late Offset _anchor;
  bool _saving = false;
  bool _saveFailed = false;

  double _sideAt(double zoom) =>
      math.min(widget.image.width, widget.image.height) / zoom;

  Rect get _source => Rect.fromCenter(
    center: _center,
    width: _sideAt(_zoom),
    height: _sideAt(_zoom),
  );

  void _adjust(double zoom, Offset center) {
    final half = _sideAt(zoom) / 2;
    setState(() {
      _zoom = zoom;
      _center = Offset(
        center.dx.clamp(half, widget.image.width - half),
        center.dy.clamp(half, widget.image.height - half),
      );
    });
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    _drawCrop(
      canvas,
      widget.image,
      _source,
      Size.square(_outputSize.toDouble()),
    );
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(_outputSize, _outputSize);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('Foto tidak bisa dibuat');
        if (mounted && ModalRoute.isCurrentOf(context) == true) {
          Navigator.pop(
            context,
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          );
        }
      } finally {
        image.dispose();
      }
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      picture.dispose();
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Atur foto profil')),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, viewport) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (viewport.maxHeight - 205).clamp(120.0, 360.0),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Geser foto atau cubit untuk memperbesar.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  AspectRatio(
                    aspectRatio: 1,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final size = constraints.biggest;
                        final middle = size.center(Offset.zero);
                        return GestureDetector(
                          onScaleStart: _saving
                              ? null
                              : (details) {
                                  _startZoom = _zoom;
                                  _anchor =
                                      _center +
                                      (details.localFocalPoint - middle) *
                                          (_source.width / size.width);
                                },
                          onScaleUpdate: _saving
                              ? null
                              : (details) {
                                  final zoom = (_startZoom * details.scale)
                                      .clamp(1.0, _maxZoom);
                                  _adjust(
                                    zoom,
                                    _anchor -
                                        (details.localFocalPoint - middle) *
                                            (_sideAt(zoom) / size.width),
                                  );
                                },
                          child: ClipOval(
                            child: CustomPaint(
                              painter: _CropPreview(widget.image, _source),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Slider(
                    value: _zoom,
                    min: 1,
                    max: _maxZoom,
                    semanticFormatterCallback: (zoom) =>
                        'Perbesaran ${zoom.toStringAsFixed(1)} kali',
                    onChanged: _saving
                        ? null
                        : (zoom) => _adjust(zoom, _center),
                  ),
                  if (_saveFailed)
                    const Text('Foto belum bisa dipotong. Coba lagi.'),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: const Text('Gunakan foto'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CropPreview extends CustomPainter {
  const _CropPreview(this.image, this.source);

  final ui.Image image;
  final Rect source;

  @override
  void paint(Canvas canvas, Size size) =>
      _drawCrop(canvas, image, source, size);

  @override
  bool shouldRepaint(_CropPreview oldDelegate) =>
      oldDelegate.image != image || oldDelegate.source != source;
}

void _drawCrop(Canvas canvas, ui.Image image, Rect source, Size size) {
  canvas.drawImageRect(
    image,
    source,
    Offset.zero & size,
    Paint()..filterQuality = FilterQuality.medium,
  );
}
