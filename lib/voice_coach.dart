import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class VoiceCoach {
  FlutterTts? _engine;
  bool available =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  bool enabled = false;

  Future<void> announce(int kilometer, Duration split) async {
    if (!available || !enabled) return;
    try {
      final engine = _engine ??= FlutterTts();
      await engine.setLanguage('id-ID');
      if (!enabled) return;
      final seconds = split.inSeconds;
      await engine.speak(
        'Kilometer $kilometer. Pace ${seconds ~/ 60} menit ${seconds % 60} detik.',
      );
    } catch (error) {
      debugPrint('coTaRun voice: ${error.runtimeType}');
    }
  }

  Future<void> stop() async {
    try {
      await _engine?.stop();
    } catch (_) {
      // Recording continues even if the system voice engine is unavailable.
    }
  }
}
