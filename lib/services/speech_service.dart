import 'dart:async';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';

class SpeechService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isInitialized = false;

  // Continuous-loop support
  bool _continuousListening = false;
  Function(String text)? _onResultCallback;

  Future<bool> initialize() async {
    if (_isInitialized) return true;

    final micStatus = await Permission.microphone.status;
    if (!micStatus.isGranted) {
      final requested = await Permission.microphone.request();
      if (!requested.isGranted) {
        debugPrint('Microphone permission denied.');
        return false;
      }
    }

    _isInitialized = await _speech.initialize(
      onError: (error) {
        debugPrint('Speech error: $error');
        // Auto-restart on error if continuous mode is active
        if (_continuousListening) {
          Future.delayed(const Duration(milliseconds: 500), _restartListening);
        }
      },
      onStatus: (status) {
        debugPrint('Speech status: $status');
        // When the engine stops (done / notListening), restart if we should be continuous
        if (_continuousListening &&
            (status == stt.SpeechToText.notListeningStatus ||
                status == 'done')) {
          Future.delayed(const Duration(milliseconds: 300), _restartListening);
        }
      },
    );
    return _isInitialized;
  }

  Future<void> _restartListening() async {
    if (!_continuousListening) return;
    if (_speech.isListening) return;
    await _startOnce(_onResultCallback!);
  }

  Future<void> _startOnce(Function(String text) onResult) async {
    try {
      await _speech.listen(
        onResult: (result) {
          if (result.recognizedWords.isNotEmpty) {
            onResult(result.recognizedWords);
          }
        },
        listenOptions: stt.SpeechListenOptions(
          listenMode: stt.ListenMode.dictation,
          cancelOnError: false,
          partialResults: true,
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 8),
        ),
      );
    } catch (e) {
      debugPrint('SpeechService listen error: $e');
      _isInitialized = false;
      if (_continuousListening) {
        await Future.delayed(const Duration(seconds: 1));
        _isInitialized = await _speech.initialize();
        if (_isInitialized) _restartListening();
      }
    }
  }

  /// Starts continuous listening. Automatically restarts whenever the engine
  /// reaches the end of a listen cycle so the mic stays active indefinitely.
  Future<void> startListening(Function(String text) onResult) async {
    if (!_isInitialized) {
      bool ready = await initialize();
      if (!ready) return;
    }
    _continuousListening = true;
    _onResultCallback = onResult;
    await _startOnce(onResult);
  }

  Future<void> stopListening() async {
    _continuousListening = false;
    _onResultCallback = null;
    if (_speech.isListening) {
      await _speech.stop();
    }
  }

  bool get isListening => _continuousListening;
}
