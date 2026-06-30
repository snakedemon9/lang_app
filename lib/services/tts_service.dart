import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';

enum TtsLanguage { english, chinese, thai }

class TtsService {
  static TtsService? _instance;
  static TtsService get instance => _instance ??= TtsService._();

  TtsService._();

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  double _speechRate = 0.5;
  bool _isPlaying = false;
  bool _userStopped = false;  // true when user explicitly stops
  Completer<void>? _playCompleter;

  /// Cached set of available languages on the device
  Set<String> _availableLanguages = {};

  /// Cached voice list
  List<Map> _voices = [];

  /// Best English voice found
  String? _bestEnglishVoice;

  bool get isPlaying => _isPlaying;
  double get speechRate => _speechRate;
  bool get thaiSupported => _availableLanguages.contains('th-TH');

  Future<void> init() async {
    if (_initialized) return;

    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(_speechRate);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);

    // Query available languages
    try {
      final langs = await _tts.getLanguages;
      if (langs is List) {
        _availableLanguages = langs.map((e) => e.toString().toLowerCase()).toSet();
      }
    } catch (_) {
      _availableLanguages = {'en-us', 'zh-cn'};
    }

    // Query available voices and find best English voice
    try {
      final voices = await _tts.getVoices;
      if (voices is List) {
        _voices = voices.cast<Map>();
        _selectBestEnglishVoice();
      }
    } catch (_) {
      // Voice selection not available
    }

    _tts.setCompletionHandler(() {
      _isPlaying = false;
      _playCompleter?.complete();
      _playCompleter = null;
    });

    _tts.setErrorHandler((msg) {
      _isPlaying = false;
      _playCompleter?.completeError(msg);
      _playCompleter = null;
    });

    _tts.setCancelHandler(() {
      _isPlaying = false;
      _playCompleter?.complete();
      _playCompleter = null;
    });

    _tts.setStartHandler(() {
      _isPlaying = true;
    });

    _initialized = true;
  }

  /// Select the best English voice available on the device.
  /// Prefer network/Neural2 voices, then US female, then any US, then any English.
  void _selectBestEnglishVoice() {
    if (_voices.isEmpty) return;

    // Priority: neural/network > us-female > us-male > any-en
    String? networkVoice;
    String? usFemale;
    String? usMale;
    String? gbFemale;
    String? anyEnglish;

    for (final voice in _voices) {
      final locale = (voice['locale'] ?? '').toString().toLowerCase();
      final name = (voice['name'] ?? '').toString().toLowerCase();

      if (!locale.startsWith('en')) continue;

      // Check for high-quality / neural voices
      // Google TTS neural voices often have "network" or "neural" in the name
      if (name.contains('network') || name.contains('neural') || name.contains('wavenet')) {
        if (locale.startsWith('en-us') && networkVoice == null) {
          networkVoice = voice['name'];
        }
      }

      // US female (typically sounds more natural for language learning)
      if (locale.startsWith('en-us')) {
        // Google TTS female voices often have 'f' in the identifier
        if (name.contains('-f-') || name.contains('female')) {
          if (usFemale == null) usFemale = voice['name'];
        } else if (usMale == null) {
          usMale = voice['name'];
        }
      }

      // British female
      if (locale.startsWith('en-gb') && gbFemale == null) {
        gbFemale = voice['name'];
      }

      // Any English voice
      if (anyEnglish == null) {
        anyEnglish = voice['name'];
      }
    }

    _bestEnglishVoice = networkVoice ?? usFemale ?? usMale ?? gbFemale ?? anyEnglish;
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate.clamp(0.0, 1.0);
    await _tts.setSpeechRate(_speechRate);
  }

  /// Convert the 0.5x–1.5x user-facing speed to flutter_tts speech rate (0.0–1.0)
  Future<void> setUserSpeed(double speed) async {
    final rate = ((speed - 0.5) / 1.0) * 0.6 + 0.15;
    await setSpeechRate(rate.clamp(0.0, 1.0));
  }

  /// Speak text in the given language
  Future<bool> speak(String text, {TtsLanguage language = TtsLanguage.english}) async {
    await init();
    await stop();

    final langCode = switch (language) {
      TtsLanguage.english => 'en-US',
      TtsLanguage.chinese => 'zh-CN',
      TtsLanguage.thai => 'th-TH',
    };

    if (!_availableLanguages.contains(langCode.toLowerCase())) {
      return false;
    }

    await _tts.setLanguage(langCode);

    // For English, use the best voice and natural parameters
    if (language == TtsLanguage.english && _bestEnglishVoice != null) {
      try {
        await _tts.setVoice({'name': _bestEnglishVoice!, 'locale': 'en-US'});
      } catch (_) {
        // Voice not available, use default
      }
      // Slightly lower pitch for more natural English
      await _tts.setPitch(0.95);
    } else if (language == TtsLanguage.chinese) {
      await _tts.setPitch(1.0);
    } else {
      await _tts.setPitch(1.0);
    }

    _playCompleter = Completer<void>();
    _isPlaying = true;
    await _tts.speak(text);

    await _playCompleter?.future;
    return true;
  }

  /// Speak English text with improved naturalness.
  /// For most sentences, speak as a whole so TTS keeps natural intonation.
  /// Only split very long sentences (>120 chars) to avoid TTS cutting off.
  Future<bool> speakEnglishNatural(String text) async {
    await init();
    await stop();

    if (!_availableLanguages.contains('en-us')) {
      return false;
    }

    await _tts.setLanguage('en-US');

    // Use best voice
    if (_bestEnglishVoice != null) {
      try {
        await _tts.setVoice({'name': _bestEnglishVoice!, 'locale': 'en-US'});
      } catch (_) {}
    }

    // Natural English parameters - normal pitch, slightly slower
    await _tts.setPitch(1.0);
    final naturalRate = (_speechRate * 0.85).clamp(0.1, 0.7);
    await _tts.setSpeechRate(naturalRate);

    _userStopped = false;
    _isPlaying = true;

    // Only split if extremely long (>120 chars), otherwise speak whole
    if (text.length <= 120) {
      _playCompleter = Completer<void>();
      _isPlaying = true;
      await _tts.speak(text);
      await _playCompleter?.future;
    } else {
      // For very long text, split at sentence boundaries only
      final chunks = _splitEnglishChunks(text);
      for (int i = 0; i < chunks.length; i++) {
        if (_userStopped) return false;

        final chunk = chunks[i].trim();
        if (chunk.isEmpty) continue;

        _playCompleter = Completer<void>();
        _isPlaying = true;
        await _tts.speak(chunk);
        await _playCompleter?.future;

        if (_userStopped) return false;

        if (i < chunks.length - 1) {
          await Future.delayed(const Duration(milliseconds: 300));
        }
      }
    }

    // Restore normal speech rate
    await _tts.setSpeechRate(_speechRate);
    await _tts.setPitch(1.0);

    return true;
  }

  /// Split English text into chunks (only used for very long text >120 chars)
  List<String> _splitEnglishChunks(String text) {
    // Split at sentence-ending punctuation only
    final sentences = text.split(RegExp(r'(?<=[.!?])\s+'));
    return sentences.where((s) => s.trim().isNotEmpty).toList();
  }

  /// Clean Thai text for TTS: remove slash-separated alternatives.
  /// Data stores pairs like "สวัสดีครับ/ค่ะ" or "ผม/ฉัน...ครับ/ค่ะ".
  /// TTS can't handle slashes, so we pick one gender's version.
  String _cleanThaiForTts(String text) {
    var clean = text;
    // Handle double slashes: pronoun + particle (e.g. "ผม/ฉันมาจากจีนครับ/ค่ะ")
    // First replace pronoun alternatives
    clean = clean.replaceAll('ผม/ฉัน', 'ผม');  // default male pronoun
    clean = clean.replaceAll('ฉัน/ผม', 'ผม');
    // Then replace particle alternatives: ครับ/ค่ะ or ครับ/คะ → keep ครับ
    clean = clean.replaceAll('ครับ/ค่ะ', 'ครับ');
    clean = clean.replaceAll('ครับ/คะ', 'ครับ');
    clean = clean.replaceAll('ค่ะ/ครับ', 'ค่ะ');
    clean = clean.replaceAll('คะ/ครับ', 'คะ');
    // Handle standalone particle entry: "ครับ / ค่ะ"
    clean = clean.replaceAll(RegExp(r'ครับ\s*/\s*ค่ะ'), 'ครับ');
    clean = clean.replaceAll(RegExp(r'ครับ\s*/\s*คะ'), 'ครับ');
    // Handle other slash-separated alternatives (e.g. "กรุณา / ช่วย")
    // For non-particle slashes, keep the first (more formal) option
    if (clean.contains('/')) {
      clean = clean.split('/').first.trim();
    }
    return clean;
  }

  Future<void> speakEnglish(String text) => speak(text, language: TtsLanguage.english);
  Future<void> speakChinese(String text) => speak(text, language: TtsLanguage.chinese);
  Future<bool> speakThai(String text) => speak(_cleanThaiForTts(text), language: TtsLanguage.thai);

  Future<void> stop() async {
    _userStopped = true;
    _isPlaying = false;
    await _tts.stop();
  }

  Future<void> pause() async {
    await _tts.pause();
  }

  Future<List<String>> getLanguages() async {
    if (_availableLanguages.isNotEmpty) {
      return _availableLanguages.toList();
    }
    final langs = await _tts.getLanguages;
    if (langs is List) {
      return langs.map((e) => e.toString()).toList();
    }
    return [];
  }

  void dispose() {
    _tts.stop();
    _initialized = false;
    _instance = null;
  }
}
