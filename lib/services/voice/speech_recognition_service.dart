import 'package:speech_to_text/speech_to_text.dart';

abstract interface class SpeechRecognitionService {
  Future<bool> initialize();
  Future<void> listen({required void Function(String text) onText});
  Future<void> stop();
}

class DeviceSpeechRecognitionService implements SpeechRecognitionService {
  DeviceSpeechRecognitionService([SpeechToText? engine])
    : _engine = engine ?? SpeechToText();
  final SpeechToText _engine;
  @override
  Future<bool> initialize() => _engine.initialize();
  @override
  Future<void> listen({required void Function(String text) onText}) async {
    await _engine.listen(
      listenOptions: SpeechListenOptions(localeId: 'hi_IN'),
      onResult: (result) =>
          onText(result.recognizedWords.trim().replaceAll(RegExp(r'\s+'), ' ')),
    );
  }

  @override
  Future<void> stop() => _engine.stop();
}
