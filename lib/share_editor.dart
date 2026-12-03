import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'run_map.dart';
import 'share_artwork.dart';
import 'share_export.dart';
import 'tracker.dart';

class ShareEditor extends StatefulWidget {
  const ShareEditor({super.key, required this.run});
  final RunSummary run;

  @override
  State<ShareEditor> createState() => _ShareEditorState();
}

class _ShareEditorState extends State<ShareEditor>
    with SingleTickerProviderStateMixin {
  final _canvas = GlobalKey();
  final _shareButton = GlobalKey();
  final _mapTiles = StoryMapTiles();
  late final _replay = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
    value: 1,
  );
  late ShareStyle _style =
      _fullRoute.isEmpty ? ShareStyle.sticker : ShareStyle.street;
  Uint8List? _photo;
  bool _picking = false;
  bool _sharing = false;
  bool _saving = false;
  late final RunRoute _fullRoute = GpsTrack.restored(widget.run).route;
  bool _showFullRoute = true;

  RunRoute get _visibleRoute =>
      _showFullRoute && _fullRoute.isNotEmpty ? _fullRoute : widget.run.route;

  bool get _busy => _picking || _sharing || _saving;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _play();
    });
  }

  @override
  void dispose() {
    _replay.dispose();
    super.dispose();
  }

  void _play() {
    if (_style == ShareStyle.street ||
        _visibleRoute.isEmpty ||
        MediaQuery.disableAnimationsOf(context)) {
      _replay.value = 1;
      return;
    }
    _replay.forward(from: 0);
  }

  void _toggleFullRoute() {
    if (_busy) return;
    setState(() => _showFullRoute = !_showFullRoute);
    _play();
  }

  void _select(ShareStyle style) {
    if (_busy) return;
    if (_style == style) return;
    if (style == ShareStyle.photo && _photo == null) {
      _choosePhoto();
      return;
    }
    _mapTiles.reset();
    setState(() => _style = style);
    _play();
  }

  Future<void> _choosePhoto() async {
    if (_busy) return;
    setState(() => _picking = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1800,
        maxHeight: 2400,
      );
      if (!mounted || file == null) return;
      final photo = await file.readAsBytes();
      if (!mounted) return;
      Object? decodeError;
      await precacheImage(
        MemoryImage(photo),
        context,
        onError: (error, _) => decodeError = error,
      );
      if (!mounted) return;
      if (decodeError != null) throw StateError('Foto tidak bisa dibaca');
      setState(() {
        _photo = photo;
        _style = ShareStyle.photo;
      });
      _play();
    } catch (_) {
      if (mounted) _message('Foto tidak bisa dibuka. Pilih foto lain.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _export({required bool save}) async {
    if (_busy) return;
    setState(() {
      _saving = save;
      _sharing = !save;
    });
    try {
      _replay.value = 1;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      if (_style == ShareStyle.street && !_mapTiles.ready) {
        _message(
          'Peta jalan belum lengkap. Tunggu peta termuat atau pilih gaya Kartu.',
        );
        return;
      }
      final boundary =
          _canvas.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final png = await renderStoryPng(boundary);
      if (!mounted) return;
      if (save) {
        final transparent = _style == ShareStyle.sticker;
        await saveStoryPng(png, transparent: transparent);
        if (mounted) {
          _message(
            transparent
                ? 'Stiker PNG transparan tersimpan di galeri.'
                : 'Gambar PNG tersimpan di galeri.',
          );
        }
        return;
      }
      final button =
          _shareButton.currentContext!.findRenderObject()! as RenderBox;
      await shareStoryPng(
        png,
        widget.run.date,
        button.localToGlobal(Offset.zero) & button.size,
      );
    } catch (_) {
      if (mounted) {
        _message(
          save
              ? 'Gagal menyimpan. Periksa izin penyimpanan lalu coba lagi.'
              : 'Gambar belum bisa dibagikan. Coba lagi.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _sharing = false;
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final street = _style == ShareStyle.street;
    final canReplay =
        !street &&
        _visibleRoute.isNotEmpty &&
        !MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Pratinjau berbagi')),
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, viewport) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            children: [
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  children: [
                    for (final (style, label) in [
                      (ShareStyle.sticker, 'Transparan'),
                      (ShareStyle.photo, 'Foto'),
                      (ShareStyle.card, 'Kartu'),
                      if (_fullRoute.isNotEmpty)
                        (ShareStyle.street, 'Peta jalan'),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selectedColor: lime,
                        selected: _style == style,
                        onSelected: _busy ? null : (_) => _select(style),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: SizedBox(
                  height: (viewport.maxHeight * .62).clamp(235.0, 560.0),
                  child: AspectRatio(
                    aspectRatio: 9 / 16,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(19),
                      child: CustomPaint(
                        painter: _style == ShareStyle.sticker
                            ? const TransparencyGrid()
                            : null,
                        child: FittedBox(
                          child: RepaintBoundary(
                            key: _canvas,
                            child: SizedBox(
                              width: storyWidth,
                              height: storyHeight,
                              child: ShareArtwork(
                                run: widget.run,
                                route: _visibleRoute,
                                replay: _replay,
                                style: _style,
                                photo: _photo,
                                mapTiles: _mapTiles,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_style == ShareStyle.photo || canReplay)
                Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      if (_style == ShareStyle.photo)
                        TextButton.icon(
                          onPressed: _busy ? null : _choosePhoto,
                          icon: const Icon(Icons.photo_outlined),
                          label: const Text('Ganti foto'),
                        ),
                      if (canReplay)
                        TextButton.icon(
                          onPressed: _busy ? null : _play,
                          icon: const Icon(Icons.replay_rounded),
                          label: const Text('Putar jejak'),
                        ),
                    ],
                  ),
                ),
              if (street)
                const Text(
                  'Peta jalan menampilkan lokasi awal dan akhir aktivitas.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted),
                )
              else if (_fullRoute.isNotEmpty) ...[
                TextButton(
                  onPressed: _busy ? null : _toggleFullRoute,
                  child: Text(
                    widget.run.route.isEmpty
                        ? (_showFullRoute
                              ? 'Sembunyikan jalur'
                              : 'Tampilkan jalur')
                        : (_showFullRoute
                              ? 'Samarkan ujung rute'
                              : 'Tampilkan rute lengkap'),
                  ),
                ),
              ] else if (_visibleRoute.isEmpty)
                const Text(
                  'Aktivitas ini belum memiliki jejak GPS untuk digambar.',
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 6),
              Text(
                _style == ShareStyle.sticker
                    ? 'Galeri bisa menampilkan area transparan dengan warna hitam. Pilih Kartu untuk latar solid atau Foto untuk memakai foto sendiri.'
                    : 'Periksa tampilan dan statistik sebelum menyimpan atau membagikan.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: muted, height: 1.4),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 11),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Row(
                children: [
                  if (canSaveStoryToGallery) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 56),
                        ),
                        onPressed: _busy ? null : () => _export(save: true),
                        icon: const Icon(Icons.download_rounded, size: 19),
                        label: Text(_saving ? 'Menyimpan…' : 'Simpan PNG'),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: FilledButton.icon(
                      key: _shareButton,
                      onPressed: _busy ? null : () => _export(save: false),
                      icon: _sharing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.ios_share_rounded),
                      label: Text(_sharing ? 'Menyiapkan…' : 'Bagikan'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
