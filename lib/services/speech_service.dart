import 'dart:async';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeechService {
  static SpeechService? _instance;
  static SpeechService get instance => _instance ??= SpeechService._();

  SpeechService._();

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _initialized = false;
  bool _isListening = false;

  bool get isListening => _isListening;
  bool get isAvailable => _initialized;

  /// Initialize speech recognition
  Future<bool> init() async {
    if (_initialized) return true;

    _initialized = await _speech.initialize(
      onError: (error) {
        _isListening = false;
      },
      onStatus: (status) {
        if (status == 'notListening' ||
            status == 'done') {
          _isListening = false;
        }
      },
      debugLogging: false,
    );

    return _initialized;
  }

  /// Start listening and return the recognized text via callback.
  /// Returns the final recognized text when listening completes.
  Future<String> listen({
    String localeId = 'en_US',
    Duration listenTimeout = const Duration(seconds: 15),
    void Function(String)? onPartialResult,
  }) async {
    if (!_initialized) {
      final ok = await init();
      if (!ok) return '';
    }

    final completer = Completer<String>();
    String lastResult = '';

    _isListening = true;

    await _speech.listen(
      onResult: (result) {
        final text = result.recognizedWords;
        if (text.isNotEmpty) {
          lastResult = text;
          onPartialResult?.call(text);
        }
        if (result.finalResult) {
          _isListening = false;
          completer.complete(lastResult);
        }
      },
      listenFor: listenTimeout,
      pauseFor: const Duration(seconds: 2),
      localeId: localeId,
      cancelOnError: true,
      partialResults: true,
      listenMode: stt.ListenMode.search,
    );

    return completer.future;
  }

  /// Stop listening
  Future<void> stop() async {
    _isListening = false;
    await _speech.stop();
  }

  /// Cancel listening
  Future<void> cancel() async {
    _isListening = false;
    await _speech.cancel();
  }

  /// Check if speech recognition is available on this device
  Future<bool> hasPermission() async {
    if (!_initialized) await init();
    return _speech.hasPermission;
  }

  /// Get available locales for English
  Future<List<stt.LocaleName>> getEnglishLocales() async {
    if (!_initialized) await init();
    final locales = await _speech.locales();
    return locales.where((l) => l.localeId.startsWith('en')).toList();
  }

  void dispose() {
    _speech.stop();
    _initialized = false;
    _instance = null;
  }
}
