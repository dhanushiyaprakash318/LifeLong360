import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Fall sensitivity profiles for multi-height detection
enum FallSensitivity {
  lowHeight, // Pocket, couch, or table drops (0.3m - 1.0m)
  standard,  // Standing height drops / everyday fall protection
  highDrop,  // High momentum drops / athletic activities
}

/// Physics-accurate fall detection using a 4-stage Gyro-Accelerated state machine:
///   Phase 1 — FREE-FALL/WEIGHTLESSNESS : Linear acceleration < threshold for ≥ min ms
///   Phase 2 — GYRO TUMBLE SPIKE        : Gyroscope angular velocity > threshold (tumble during fall/impact)
///   Phase 3 — IMPACT SPIKE             : Sudden deceleration spike > impact threshold
///   Phase 4 — STILLNESS                : Phone remains still post-impact
class FallDetectionService {
  double freeFallThreshold;
  double impactThreshold;
  int freeFallMinMs;
  int impactWindowMs;
  int stillnessWindowMs;
  double stillnessThreshold;
  double gyroTumbleThreshold;
  FallSensitivity sensitivity;

  StreamSubscription<UserAccelerometerEvent>? _accelSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;

  bool _isMonitoring = false;
  DateTime? _freeFallStartTime;
  bool _freeFallActive = false;
  bool _gyroTumbleConfirmed = false;
  bool _impactDetected = false;
  DateTime? _impactTime;
  double _lastGyroMag = 0;
  double _peakGyroInWindow = 0;

  FallDetectionService({
    this.sensitivity = FallSensitivity.standard,
    double? freeFallThreshold,
    double? impactThreshold,
    int? freeFallMinMs,
    this.impactWindowMs = 1500,
    this.stillnessWindowMs = 300,
    this.stillnessThreshold = 2.5,
    double? gyroTumbleThreshold,
  })  : freeFallThreshold = freeFallThreshold ?? _getDefaultFreeFall(sensitivity),
        impactThreshold = impactThreshold ?? _getDefaultImpact(sensitivity),
        freeFallMinMs = freeFallMinMs ?? _getDefaultMinMs(sensitivity),
        gyroTumbleThreshold = gyroTumbleThreshold ?? _getDefaultGyro(sensitivity);

  static double _getDefaultFreeFall(FallSensitivity s) {
    switch (s) {
      case FallSensitivity.lowHeight:
        return 6.5; // catches quick low-height dips
      case FallSensitivity.standard:
        return 5.5; // catches standard drops from waist/table
      case FallSensitivity.highDrop:
        return 4.0; // strict free-fall
    }
  }

  static double _getDefaultImpact(FallSensitivity s) {
    switch (s) {
      case FallSensitivity.lowHeight:
        return 12.0; // low impact force on carpet/soft surface
      case FallSensitivity.standard:
        return 15.0; // standard floor impact
      case FallSensitivity.highDrop:
        return 22.0; // hard surface high impact
    }
  }

  static int _getDefaultMinMs(FallSensitivity s) {
    switch (s) {
      case FallSensitivity.lowHeight:
        return 60; // 60ms for low height
      case FallSensitivity.standard:
        return 80; // 80ms standard
      case FallSensitivity.highDrop:
        return 120; // 120ms high drop
    }
  }

  static double _getDefaultGyro(FallSensitivity s) {
    switch (s) {
      case FallSensitivity.lowHeight:
        return 1.8; // rad/s
      case FallSensitivity.standard:
        return 2.2; // rad/s
      case FallSensitivity.highDrop:
        return 2.8; // rad/s
    }
  }

  void setSensitivity(FallSensitivity newSensitivity) {
    sensitivity = newSensitivity;
    freeFallThreshold = _getDefaultFreeFall(newSensitivity);
    impactThreshold = _getDefaultImpact(newSensitivity);
    freeFallMinMs = _getDefaultMinMs(newSensitivity);
    gyroTumbleThreshold = _getDefaultGyro(newSensitivity);
    debugPrint('⚙️ Fall detection preset changed to: ${newSensitivity.name}');
  }

  double get lastGyroMag => _lastGyroMag;
  double get peakGyroInWindow => _peakGyroInWindow;

  /// Manually triggers a simulated physics-accurate fall sequence.
  /// Useful for desktop, web, or emulator testing when physical motion hardware is unavailable.
  void simulatePhysicsFall({required void Function() onPossibleFall}) async {
    debugPrint('🧪 Starting Simulated Physics Fall Sequence...');
    _freeFallActive = true;
    _freeFallStartTime = DateTime.now();

    // Phase 1: Free fall (0.5 m/s² accel, 3.5 rad/s tumble) for 150ms
    _lastGyroMag = 3.5;
    _peakGyroInWindow = 3.5;
    _gyroTumbleConfirmed = true;
    await Future.delayed(const Duration(milliseconds: 150));

    // Phase 2: Impact spike (24.0 m/s² impact accel)
    _freeFallActive = false;
    _impactDetected = true;
    _impactTime = DateTime.now();
    debugPrint('💥 Simulated Impact: 24.0 m/s²');
    await Future.delayed(const Duration(milliseconds: 320));

    // Phase 3: Stillness (<1.0 m/s² accel)
    debugPrint('🚨 SIMULATED FALL CONFIRMED!');
    _impactDetected = false;
    _impactTime = null;
    _gyroTumbleConfirmed = false;
    _peakGyroInWindow = 0;
    onPossibleFall();
  }

  void start({required void Function() onPossibleFall}) {
    if (_isMonitoring) return;
    _isMonitoring = true;

    // ── Stream 1: Gyroscope rotation monitoring ────────────────────
    try {
      _gyroSub = gyroscopeEventStream(
        samplingPeriod: const Duration(milliseconds: 40),
      ).listen((e) {
        final gMag = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
        _lastGyroMag = gMag;
        if (gMag > _peakGyroInWindow) {
          _peakGyroInWindow = gMag;
        }

        // Tumble detection check
        if (gMag >= gyroTumbleThreshold) {
          _gyroTumbleConfirmed = true;
        }
      }, onError: (e) {
        debugPrint('Gyro stream info (non-mobile or permission): $e');
      });
    } catch (e) {
      debugPrint('Gyroscope init error: $e');
    }

    // ── Stream 2: User Accelerometer state machine ───────────────
    try {
      _accelSub = userAccelerometerEventStream(
        samplingPeriod: const Duration(milliseconds: 35),
      ).listen((event) {
        final mag = sqrt(
          event.x * event.x + event.y * event.y + event.z * event.z,
        );
        final now = DateTime.now();

        // ── Phase 1: Free-fall / Weightlessness detection ─────────
        if (mag < freeFallThreshold) {
          if (!_freeFallActive) {
            _freeFallActive = true;
            _freeFallStartTime = now;
            _peakGyroInWindow = _lastGyroMag;
          }
        } else {
          if (_freeFallActive) {
            final freeFallDuration = now.difference(_freeFallStartTime!).inMilliseconds;

            // Confirm freefall if duration threshold met OR if intense gyro tumbling occurred
            if (freeFallDuration >= freeFallMinMs || _gyroTumbleConfirmed) {
              _impactDetected = false;
              debugPrint('✈️ Free-fall/Drop phase confirmed: ${freeFallDuration}ms (Gyro peak: ${_peakGyroInWindow.toStringAsFixed(2)} rad/s)');

              // ── Phase 2 & 3: Impact + Gyro Tumble check ───────────────
              if (mag > impactThreshold || (_gyroTumbleConfirmed && mag > (impactThreshold * 0.8))) {
                _impactDetected = true;
                _impactTime = now;
                debugPrint('💥 Impact detected: ${mag.toStringAsFixed(2)} m/s²');
              }
            }
            _freeFallActive = false;
            _freeFallStartTime = null;
          } else if (_impactDetected && _impactTime != null) {
            final sinceImpact = now.difference(_impactTime!).inMilliseconds;

            // ── Phase 4: Stillness check after impact ─────────────
            if (sinceImpact >= stillnessWindowMs) {
              if (mag < stillnessThreshold) {
                // Real fall confirmed across multi-height algorithm
                debugPrint('🚨 FALL CONFIRMED! Accel: ${mag.toStringAsFixed(2)} m/s², Gyro: ${_lastGyroMag.toStringAsFixed(2)} rad/s');
                _impactDetected = false;
                _impactTime = null;
                _gyroTumbleConfirmed = false;
                _peakGyroInWindow = 0;
                onPossibleFall();
              } else {
                // Active user movement post-impact — false positive
                _impactDetected = false;
                _impactTime = null;
                _gyroTumbleConfirmed = false;
                debugPrint('❌ Fall cancelled — active movement after impact');
              }
            } else if (mag > impactThreshold && sinceImpact < impactWindowMs) {
              _impactTime = now;
            }
          }
        }
      }, onError: (e) {
        debugPrint('Accelerometer stream info (non-mobile or permission): $e');
      });
    } catch (e) {
      debugPrint('Accelerometer init error: $e');
    }
  }

  void stop() {
    _isMonitoring = false;
    _freeFallActive = false;
    _freeFallStartTime = null;
    _impactDetected = false;
    _impactTime = null;
    _gyroTumbleConfirmed = false;
    _peakGyroInWindow = 0;
    _accelSub?.cancel();
    _gyroSub?.cancel();
    _accelSub = null;
    _gyroSub = null;
  }

  bool get isMonitoring => _isMonitoring;
}


