import 'dart:async';
import 'package:flutter/material.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';
import 'emergency_active_screen.dart';

class SosCountdownScreen extends StatefulWidget {
  final UserProfile profile;
  final String emergencyType;
  const SosCountdownScreen({super.key, required this.profile, required this.emergencyType});
  @override
  State<SosCountdownScreen> createState() => _SosCountdownScreenState();
}

class _SosCountdownScreenState extends State<SosCountdownScreen> {
  static const int _totalSeconds = 10;
  int _secondsLeft = _totalSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        t.cancel();
        _proceed();
      }
    });
  }

  void _proceed() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => EmergencyActiveScreen(profile: widget.profile, emergencyType: widget.emergencyType)),
    );
  }

  void _cancel() {
    _timer?.cancel();
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = _secondsLeft / _totalSeconds;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.dangerGradient),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 44),
                const SizedBox(height: 16),
                const Text('Emergency detected', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(_labelFor(widget.emergencyType), style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 40),
                SizedBox(
                  width: 200, height: 200,
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox(
                      width: 200, height: 200,
                      child: CircularProgressIndicator(
                        value: progress, strokeWidth: 8, backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation(Colors.white),
                      ),
                    ),
                    Text('$_secondsLeft', style: const TextStyle(color: Colors.white, fontSize: 64, fontWeight: FontWeight.w900)),
                  ]),
                ),
                const SizedBox(height: 40),
                const Text("Contacting your emergency contacts if this isn't cancelled",
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _cancel,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.danger),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text("I'm safe — cancel", style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  String _labelFor(String type) {
    switch (type) {
      case 'fall_detected': return 'A possible fall was detected';
      case 'voice': return 'Triggered by voice command';
      default: return 'Manual SOS triggered';
    }
  }
}
