import 'package:flutter/material.dart';
import '../services/sensor_service.dart';

class SensorProvider extends ChangeNotifier {
  final SensorService _sensorService = SensorService();

  bool _isMonitoring = false;
  bool get isMonitoring => _isMonitoring;

  bool _fallDetected = false;
  bool get fallDetected => _fallDetected;

  void startMonitoring(VoidCallback onFallDetected) {
    if (_isMonitoring) return;
    _isMonitoring = true;
    _sensorService.startMonitoring(() {
      if (!_fallDetected) {
        _fallDetected = true;
        notifyListeners();
        onFallDetected();
        // Reset after 3 seconds to avoid repeated triggers
        Future.delayed(const Duration(seconds: 3), () {
          _fallDetected = false;
          notifyListeners();
        });
      }
    });
    notifyListeners();
  }

  void stopMonitoring() {
    _sensorService.stopMonitoring();
    _isMonitoring = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _sensorService.dispose();
    super.dispose();
  }
}
