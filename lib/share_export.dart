import 'dart:ui' show ImageByteFormat;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';

const storyWidth = 360.0;
const storyHeight = 640.0;

bool get canSaveStoryToGallery =>
    !kIsWeb &&
    switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS ||
      TargetPlatform.windows => true,
      _ => false,
    };

Future<void> saveStoryPng(Uint8List png, {required bool transparent}) async {
  if (!await Gal.hasPermission() && !await Gal.requestPermission()) {
    throw StateError('Penyimpanan galeri ditolak');
  }
  final style = transparent ? 'transparan' : 'story';
  await Gal.putImageBytes(
    png,
    name: 'cotarun-$style-${DateTime.now().millisecondsSinceEpoch}',
  );
}

Future<Uint8List> renderStoryPng(RenderRepaintBoundary boundary) async {
  final image = await boundary.toImage(pixelRatio: 3);
  try {
    if (image.width != 1080 || image.height != 1920) {
      throw StateError('Ukuran kartu tidak sesuai ukuran Story');
    }
    final data = await image.toByteData(format: ImageByteFormat.png);
    if (data == null) throw StateError('PNG tidak dapat dibuat');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
  }
}

Future<void> shareStoryPng(Uint8List png, DateTime date, Rect origin) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(png, mimeType: 'image/png')],
      fileNameOverrides: ['cotarun-${date.year}-${date.month}-${date.day}.png'],
      sharePositionOrigin: origin,
    ),
  );
}
