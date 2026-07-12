import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:flutter/foundation.dart';

class SensorService {
  StreamSubscription<AccelerometerEvent>? _subscription;

  // Threshold in m/s² for fall/impact detection
  static const double _fallThreshold = 25.0;

  bool _isMonitoring = false;
  bool get isMonitoring => _isMonitoring;

  /// Start monitoring accelerometer. Calls [onFallDetected] when a
  /// sudden impact exceeds [_fallThreshold].
  void startMonitoring(VoidCallback onFallDetected) {
    if (_isMonitoring) return;
    _isMonitoring = true;

    _subscription = accelerometerEventStream(
      samplingPeriod: SensorInterval.normalInterval,
    ).listen(
      (AccelerometerEvent event) {
        final magnitude =
            sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
        if (magnitude > _fallThreshold) {
          debugPrint(
              'Fall detected! Magnitude: $magnitude m/s²');
          onFallDetected();
        }
      },
      onError: (e) => debugPrint('Sensor error: $e'),
      cancelOnError: false,
    );
  }

  void stopMonitoring() {
    _subscription?.cancel();
    _subscription = null;
    _isMonitoring = false;
  }

  void dispose() {
    stopMonitoring();
  }
}
