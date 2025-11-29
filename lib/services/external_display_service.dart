import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';

/// Service for managing external display video playback on iOS
///
/// This service enables video playback on external displays (USB-C monitors,
/// smart glasses, etc.) and allows the phone screen to be turned off while
/// video continues playing on the external display.
class ExternalDisplayService {
  static const MethodChannel _channel = MethodChannel('com.plezy.external_display');

  static ExternalDisplayService? _instance;

  final _externalDisplayEventController = StreamController<ExternalDisplayEvent>.broadcast();

  /// Stream of external display events
  Stream<ExternalDisplayEvent> get events => _externalDisplayEventController.stream;

  ExternalDisplayService._() {
    _setupEventHandler();
  }

  /// Get the singleton instance
  static ExternalDisplayService get instance {
    _instance ??= ExternalDisplayService._();
    return _instance!;
  }

  void _setupEventHandler() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onExternalDisplayEvent') {
        final args = call.arguments as Map<dynamic, dynamic>;
        final event = args['event'] as String;

        switch (event) {
          case 'screenConnected':
            _externalDisplayEventController.add(ExternalDisplayEvent.screenConnected);
            break;
          case 'screenDisconnected':
            _externalDisplayEventController.add(ExternalDisplayEvent.screenDisconnected);
            break;
          case 'playbackStarted':
            _externalDisplayEventController.add(ExternalDisplayEvent.playbackStarted);
            break;
          default:
            print('[ExternalDisplay] Unknown event: $event');
        }
      }
    });
  }

  /// Check if an external screen is currently connected
  Future<bool> isExternalScreenConnected() async {
    if (!Platform.isIOS) return false;

    try {
      final result = await _channel.invokeMethod<bool>('isExternalScreenConnected');
      return result ?? false;
    } catch (e) {
      print('[ExternalDisplay] Error checking external screen: $e');
      return false;
    }
  }

  /// Play a video on the external display
  ///
  /// [url] - The video URL to play
  Future<bool> playVideo(String url) async {
    if (!Platform.isIOS) return false;

    try {
      final result = await _channel.invokeMethod<bool>('playVideo', {'url': url});
      return result ?? false;
    } catch (e) {
      print('[ExternalDisplay] Error playing video: $e');
      return false;
    }
  }

  /// Pause playback on the external display
  Future<void> pausePlayback() async {
    if (!Platform.isIOS) return;

    try {
      await _channel.invokeMethod('pausePlayback');
    } catch (e) {
      print('[ExternalDisplay] Error pausing playback: $e');
    }
  }

  /// Resume playback on the external display
  Future<void> resumePlayback() async {
    if (!Platform.isIOS) return;

    try {
      await _channel.invokeMethod('resumePlayback');
    } catch (e) {
      print('[ExternalDisplay] Error resuming playback: $e');
    }
  }

  /// Stop playback on the external display
  Future<void> stopPlayback() async {
    if (!Platform.isIOS) return;

    try {
      await _channel.invokeMethod('stopPlayback');
    } catch (e) {
      print('[ExternalDisplay] Error stopping playback: $e');
    }
  }

  /// Seek to a specific position in the video
  ///
  /// [seconds] - The position in seconds to seek to
  Future<void> seekTo(double seconds) async {
    if (!Platform.isIOS) return;

    try {
      await _channel.invokeMethod('seekTo', {'seconds': seconds});
    } catch (e) {
      print('[ExternalDisplay] Error seeking: $e');
    }
  }

  /// Set the playback rate
  ///
  /// [rate] - The playback rate (1.0 = normal speed)
  Future<void> setPlaybackRate(double rate) async {
    if (!Platform.isIOS) return;

    try {
      await _channel.invokeMethod('setPlaybackRate', {'rate': rate});
    } catch (e) {
      print('[ExternalDisplay] Error setting playback rate: $e');
    }
  }

  /// Get the current playback position in seconds
  Future<double> getCurrentTime() async {
    if (!Platform.isIOS) return 0.0;

    try {
      final result = await _channel.invokeMethod<double>('getCurrentTime');
      return result ?? 0.0;
    } catch (e) {
      print('[ExternalDisplay] Error getting current time: $e');
      return 0.0;
    }
  }

  /// Get the total duration of the video in seconds
  Future<double> getDuration() async {
    if (!Platform.isIOS) return 0.0;

    try {
      final result = await _channel.invokeMethod<double>('getDuration');
      return result ?? 0.0;
    } catch (e) {
      print('[ExternalDisplay] Error getting duration: $e');
      return 0.0;
    }
  }

  void dispose() {
    _externalDisplayEventController.close();
  }
}

/// Events emitted by the external display service
enum ExternalDisplayEvent {
  /// An external screen was connected
  screenConnected,

  /// An external screen was disconnected
  screenDisconnected,

  /// Playback started on the external display
  playbackStarted,
}
