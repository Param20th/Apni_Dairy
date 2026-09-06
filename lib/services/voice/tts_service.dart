import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  TtsService([FlutterTts? engine]) : _engine = engine ?? FlutterTts();
  final FlutterTts _engine;
  Future<void> speak(String text, {String locale = 'hi-IN'}) async {
    await _engine.stop();
    await _engine.setLanguage(locale);
    await _engine.setSpeechRate(.45);
    await _engine.speak(text);
  }

  Future<void> stop() => _engine.stop();
}
