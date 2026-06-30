package com.example.lang_app

import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.lang_app/media"
    private var mediaSession: MediaSession? = null
    private var methodChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setupMediaSession()
    }

    override fun onResume() {
        super.onResume()
        mediaSession?.isActive = true
    }

    private fun setupMediaSession() {
        try {
            mediaSession = MediaSession(this, "LangAppMediaSession")

            mediaSession?.setCallback(object : MediaSession.Callback() {
                override fun onPlay() {
                    sendToFlutter("play")
                }

                override fun onPause() {
                    sendToFlutter("pause")
                }

                override fun onSkipToNext() {
                    sendToFlutter("next")
                }

                override fun onSkipToPrevious() {
                    sendToFlutter("previous")
                }

                override fun onStop() {
                    sendToFlutter("stop")
                }
            })

            mediaSession?.isActive = true

            // Set initial metadata (shows on lock screen / notification)
            val metadata = MediaMetadata.Builder()
                .putString(MediaMetadata.METADATA_KEY_TITLE, "我的语言助手")
                .putString(MediaMetadata.METADATA_KEY_ARTIST, "播放模式")
                .build()
            mediaSession?.setMetadata(metadata)

            // Set initial state as paused (ready to play)
            updatePlaybackState(false)
        } catch (e: Exception) {
            // MediaSession not available on this device
        }
    }

    private fun setupMethodChannel(messenger: io.flutter.plugin.common.BinaryMessenger) {
        if (methodChannel != null) return

        methodChannel = MethodChannel(messenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "setPlaying" -> {
                    val isPlaying = call.arguments as? Boolean ?: false
                    updatePlaybackState(isPlaying)
                    result.success(null)
                }
                "setMetadata" -> {
                    try {
                        val args = call.arguments as? Map<*, *>
                        val title = args?.get("title") as? String ?: "我的语言助手"
                        val artist = args?.get("artist") as? String ?: "播放模式"
                        val metadata = MediaMetadata.Builder()
                            .putString(MediaMetadata.METADATA_KEY_TITLE, title)
                            .putString(MediaMetadata.METADATA_KEY_ARTIST, artist)
                            .build()
                        mediaSession?.setMetadata(metadata)
                    } catch (e: Exception) {
                        // Ignore metadata errors
                    }
                    result.success(null)
                }
                "dispose" -> {
                    mediaSession?.isActive = false
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun updatePlaybackState(isPlaying: Boolean) {
        val stateBuilder = PlaybackState.Builder()

        if (isPlaying) {
            stateBuilder
                .setActions(
                    PlaybackState.ACTION_PLAY_PAUSE or
                    PlaybackState.ACTION_PAUSE or
                    PlaybackState.ACTION_STOP or
                    PlaybackState.ACTION_SKIP_TO_NEXT or
                    PlaybackState.ACTION_SKIP_TO_PREVIOUS
                )
                .setState(PlaybackState.STATE_PLAYING, PlaybackState.PLAYBACK_POSITION_UNKNOWN, 1.0f)
        } else {
            stateBuilder
                .setActions(
                    PlaybackState.ACTION_PLAY_PAUSE or
                    PlaybackState.ACTION_PLAY or
                    PlaybackState.ACTION_SKIP_TO_NEXT or
                    PlaybackState.ACTION_SKIP_TO_PREVIOUS
                )
                .setState(PlaybackState.STATE_PAUSED, PlaybackState.PLAYBACK_POSITION_UNKNOWN, 0.0f)
        }

        mediaSession?.setPlaybackState(stateBuilder.build())
    }

    private fun sendToFlutter(action: String) {
        try {
            if (methodChannel == null && flutterEngine != null) {
                setupMethodChannel(flutterEngine!!.dartExecutor.binaryMessenger)
            }
            methodChannel?.invokeMethod("mediaButton", action)
        } catch (e: Exception) {
            // Flutter engine not ready
        }
    }

    override fun onDestroy() {
        mediaSession?.isActive = false
        mediaSession?.release()
        mediaSession = null
        super.onDestroy()
    }
}
