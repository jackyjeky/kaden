import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/app_settings.dart';

/// Optional per-km / per-mile spoken audio cues using free on-device TTS.
class AudioCueService {
  FlutterTts? _tts;
  bool _initialized = false;

  Future<void> _ensureReady() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;
    try {
      final tts = FlutterTts();
      await tts.setLanguage('en-US');
      await tts.setSpeechRate(0.5);
      await tts.setVolume(1.0);
      _tts = tts;
    } catch (_) {
      _tts = null;
    }
  }

  Future<void> announceSplit({
    required int splitNumber,
    required double splitPaceSecPerKm,
    required DistanceUnit unit,
  }) async {
    try {
      await _ensureReady();
      if (_tts == null) return;
      final scaled =
          unit == DistanceUnit.mi ? splitPaceSecPerKm * 1.609344 : splitPaceSecPerKm;
      final totalSec = scaled.round().clamp(60, 1800);
      final min = totalSec ~/ 60;
      final sec = totalSec % 60;
      final unitWord = unit == DistanceUnit.mi ? 'Mile' : 'Kilometer';
      await _tts!.speak(
        '$unitWord $splitNumber. Pace $min minutes $sec seconds per ${unitWord.toLowerCase()}.',
      );
    } catch (_) {
      // Audio cues are best-effort and must never interrupt GPS tracking.
    }
  }

  Future<void> announceMessage(String text) async {
    try {
      await _ensureReady();
      if (_tts == null) return;
      await _tts!.speak(text);
    } catch (_) {
      // Best-effort.
    }
  }

  Future<void> dispose() async {
    try {
      await _tts?.stop();
    } catch (_) {
      // Ignore during teardown.
    }
  }
}
