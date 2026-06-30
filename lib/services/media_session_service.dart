import 'dart:async';
import 'package:flutter/services.dart';

/// Service to handle media button events (bluetooth headset controls)
/// Communicates with native Android MediaSession via MethodChannel
class MediaSessionService {
  static MediaSessionService? _instance;
  static MediaSessionService get instance => _instance ??= MediaSessionService._();

  MediaSessionService._();

  static const _channel = MethodChannel('com.example.lang_app/media');

  final _controller = StreamController<String>.broadcast();
  Stream<String> get onMediaButton => _controller.stream;

  bool _initialized = false;

  /// Initialize the media session service and listen for native events
  void init() {
    if (_initialized) return;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'mediaButton') {
        final action = call.arguments as String?;
        if (action != null) {
          _controller.add(action);
        }
      }
    });

    _initialized = true;
  }

  /// Update the native MediaSession playback state
  /// Call this when playback starts/stops so the system knows
  /// to route media button events to our app
  Future<void> setPlaying(bool isPlaying) async {
    try {
      await _channel.invokeMethod('setPlaying', isPlaying);
    } catch (_) {
      // MediaSession not available (e.g., iOS or unsupported)
    }
  }

  /// Update the metadata shown on the lock screen / notification
  Future<void> setMetadata({String? title, String? artist}) async {
    try {
      await _channel.invokeMethod('setMetadata', {
        'title': title ?? '我的语言助手',
        'artist': artist ?? '播放模式',
      });
    } catch (_) {}
  }

  void dispose() {
    _controller.close();
    _initialized = false;
  }
}
