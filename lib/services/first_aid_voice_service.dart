import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Handles text-to-speech voice guidance and CPR Metronome audio ticks (110 BPM).
class FirstAidVoiceService {
  static final FirstAidVoiceService _instance =
      FirstAidVoiceService._internal();
  factory FirstAidVoiceService() => _instance;
  FirstAidVoiceService._internal() {
    _initTts();
  }

  final FlutterTts _tts = FlutterTts();
  bool _ttsInitialized = false;

  Timer? _metronomeTimer;
  bool _isMetronomeRunning = false;
  int _currentBeat = 0;
  final int bpm = 110;

  bool get isMetronomeRunning => _isMetronomeRunning;
  int get currentBeat => _currentBeat;

  Future<void> _initTts() async {
    if (_ttsInitialized) return;
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.48); // Slightly slower for clear emergency guidance
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _ttsInitialized = true;
    } catch (e) {
      debugPrint('TTS init warning: $e');
    }
  }

  /// Speaks first aid voice script out loud via Text-To-Speech engine.
  Future<void> speakScript(String script) async {
    debugPrint('🗣️ Speaking FirstAid Voice Script: "$script"');
    try {
      await _initTts();
      await _tts.stop(); // Stop any ongoing speech first
      await _tts.speak(script);
    } catch (e) {
      debugPrint('TTS speak error: $e');
    }
  }

  /// Alias for speakScript — shorthand used across screens.
  Future<void> speak(String text) => speakScript(text);

  /// Stops any playing speech output.
  Future<void> stopSpeech() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  /// Starts 110 BPM CPR compression rhythm timer (~545ms interval).
  void startCprMetronome({required Function(int beat) onBeat}) {
    if (_isMetronomeRunning) return;
    _isMetronomeRunning = true;
    _currentBeat = 0;

    final intervalMs = (60000 / bpm).round(); // ~545 ms per beat
    _metronomeTimer = Timer.periodic(Duration(milliseconds: intervalMs), (t) {
      _currentBeat = (_currentBeat % 30) + 1;
      onBeat(_currentBeat);
    });
  }

  /// Stops CPR Metronome timer.
  void stopCprMetronome() {
    _isMetronomeRunning = false;
    _metronomeTimer?.cancel();
    _metronomeTimer = null;
    _currentBeat = 0;
  }

  /// Stops all active voice and metronome output.
  void stop() {
    stopCprMetronome();
    stopSpeech();
  }

  void dispose() {
    stop();
  }
}
