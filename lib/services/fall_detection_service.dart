import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';

/// Heuristic, not clinical-grade: impact-magnitude spike triggers
/// onPossibleFall. The 10s SOS countdown screen is the real false-alarm
/// safety net — tune impactThreshold against real test drops.
class FallDetectionService {
  final double impactThreshold;
  StreamSubscription<AccelerometerEvent>? _sub;

  FallDetectionService({this.impactThreshold = 28.0});

  void start({required void Function() onPossibleFall}) {
    _sub = accelerometerEventStream(samplingPeriod: const Duration(milliseconds: 50)).listen((event) {
      final magnitude = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
      if (magnitude > impactThreshold) {
        onPossibleFall();
      }
    });
  }

  void stop() => _sub?.cancel();
}
