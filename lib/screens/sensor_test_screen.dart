import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../models/user_profile.dart';
import '../services/fall_detection_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import 'sos_countdown_screen.dart';

class SensorTestScreen extends StatefulWidget {
  const SensorTestScreen({super.key});

  @override
  State<SensorTestScreen> createState() => _SensorTestScreenState();
}

class _SensorTestScreenState extends State<SensorTestScreen> {
  double _accelX = 0, _accelY = 0, _accelZ = 0;
  double _gyroX = 0, _gyroY = 0, _gyroZ = 0;
  double _accelMag = 0;
  double _gyroMag = 0;
  double _peakAccel = 0;
  double _peakGyro = 0;

  String _phase = 'Monitoring...';
  Color _phaseColor = AppColors.textSecondary;
  bool _fallAlertShown = false;
  FallSensitivity _currentSensitivity = FallSensitivity.standard;

  StreamSubscription<UserAccelerometerEvent>? _accelSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;
  final FallDetectionService _fallDetector = FallDetectionService();
  final StorageService _storage = StorageService();
  UserProfile? _profile;

  @override
  void initState() {
    super.initState();
    _storage.loadProfile().then((p) {
      if (mounted) setState(() => _profile = p);
    });

    _storage.loadSensitivity().then((s) {
      if (mounted) {
        setState(() {
          _currentSensitivity = s;
          _fallDetector.setSensitivity(s);
        });
      }
    });

    _accelSub = userAccelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 40),
    ).listen((e) {
      if (!mounted) return;
      final mag = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      setState(() {
        _accelX = e.x;
        _accelY = e.y;
        _accelZ = e.z;
        _accelMag = mag;
        if (mag > _peakAccel) _peakAccel = mag;

        if (mag < _fallDetector.freeFallThreshold) {
          _phase = '✈️ Phase 1: Free-fall / Drop detected!';
          _phaseColor = AppColors.amberInfo;
        } else if (mag > _fallDetector.impactThreshold) {
          _phase = '💥 Phase 2: Impact spike!';
          _phaseColor = AppColors.danger;
        } else if (_gyroMag > _fallDetector.gyroTumbleThreshold) {
          _phase = '🔄 Phase 3: Gyro Tumble spike!';
          _phaseColor = const Color(0xFF9D7FF5);
        } else if (mag < _fallDetector.stillnessThreshold) {
          _phase = '🧍 Phase 4: Stillness check';
          _phaseColor = AppColors.safe;
        } else {
          _phase = '✅ Normal movement';
          _phaseColor = AppColors.textSecondary;
        }
      });
    });

    _gyroSub = gyroscopeEventStream(
      samplingPeriod: const Duration(milliseconds: 40),
    ).listen((e) {
      if (!mounted) return;
      final mag = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
      setState(() {
        _gyroX = e.x;
        _gyroY = e.y;
        _gyroZ = e.z;
        _gyroMag = mag;
        if (mag > _peakGyro) _peakGyro = mag;
      });
    });

    // Run real fall detection algorithm in test mode
    _fallDetector.start(onPossibleFall: () {
      if (_fallAlertShown || !mounted) return;
      _fallAlertShown = true;
      final profile = _profile ?? UserProfile.empty();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SosCountdownScreen(
            profile: profile,
            emergencyType: 'fall_detected',
          ),
        ),
      ).then((_) {
        if (mounted) setState(() => _fallAlertShown = false);
      });
    });
  }

  @override
  void dispose() {
    _fallDetector.stop();
    _accelSub?.cancel();
    _gyroSub?.cancel();
    super.dispose();
  }

  void _resetPeaks() => setState(() {
        _peakAccel = 0;
        _peakGyro = 0;
      });

  void _updateSensitivity(FallSensitivity s) {
    setState(() {
      _currentSensitivity = s;
      _fallDetector.setSensitivity(s);
    });
    _storage.saveSensitivity(s);
  }

  void _triggerSimulatedFall() {
    setState(() {
      _accelMag = 0.5;
      _gyroMag = 3.5;
      _peakGyro = 3.5;
      _phase = '✈️ Simulated Free-fall & Tumble...';
      _phaseColor = AppColors.amberInfo;
    });
    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted) {
        setState(() {
          _accelMag = 24.5;
          _peakAccel = 24.5;
          _phase = '💥 Simulated Ground Impact!';
          _phaseColor = AppColors.danger;
        });
      }
    });
    _fallDetector.simulatePhysicsFall(onPossibleFall: () {
      if (_fallAlertShown || !mounted) return;
      _fallAlertShown = true;
      final profile = _profile ?? UserProfile.empty();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SosCountdownScreen(
            profile: profile,
            emergencyType: 'fall_detected',
          ),
        ),
      ).then((_) {
        if (mounted) setState(() => _fallAlertShown = false);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      appBar: AppBar(
        title: const Text('Sensor Live Diagnostic'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetPeaks,
            tooltip: 'Reset Peaks',
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.bgGradient),
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            // ── Phase status banner ──────────────────────────────
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _phaseColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _phaseColor.withValues(alpha: 0.5)),
              ),
              child: Text(
                _phase,
                style: TextStyle(
                  color: _phaseColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Simulation Action Card for Testing ───────────────
            GlassCard(
              tint: AppColors.amberInfo.withValues(alpha: 0.1),
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.play_circle_fill, color: AppColors.amberInfo, size: 24),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Test Physics Fall Simulation',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _triggerSimulatedFall,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.amberInfo,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.flash_on, size: 16),
                        label: const Text('Simulate Drop', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Runs a real 4-stage physics fall simulation (Freefall → Gyro Tumble → Ground Impact). Perfect for testing on Desktop, Web, or Emulators without physical motion hardware.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Drop Sensitivity Presets Selector ────────────────

            GlassCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Fall Detection Sensitivity (Height Target):',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _PresetChip(
                        label: 'Low Height',
                        subText: '0.3 - 1.0m (Pocket/Couch)',
                        isSelected: _currentSensitivity == FallSensitivity.lowHeight,
                        color: AppColors.amberInfo,
                        onTap: () => _updateSensitivity(FallSensitivity.lowHeight),
                      ),
                      const SizedBox(width: 8),
                      _PresetChip(
                        label: 'Standard',
                        subText: 'Waist & Standing',
                        isSelected: _currentSensitivity == FallSensitivity.standard,
                        color: AppColors.safe,
                        onTap: () => _updateSensitivity(FallSensitivity.standard),
                      ),
                      const SizedBox(width: 8),
                      _PresetChip(
                        label: 'High Drop',
                        subText: 'High Momentum',
                        isSelected: _currentSensitivity == FallSensitivity.highDrop,
                        color: AppColors.danger,
                        onTap: () => _updateSensitivity(FallSensitivity.highDrop),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Accelerometer ────────────────────────────────────
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.sensors, color: AppColors.amberInfo, size: 22),
                    const SizedBox(width: 8),
                    const Text('Accelerometer', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                    const Spacer(),
                    _LiveBadge(color: AppColors.amberInfo),
                  ]),
                  const SizedBox(height: 12),
                  _SensorRow('X', _accelX, 'm/s²'),
                  _SensorRow('Y', _accelY, 'm/s²'),
                  _SensorRow('Z', _accelZ, 'm/s²'),
                  const Divider(height: 20, color: Colors.white24),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Magnitude: ${_accelMag.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.safe, fontWeight: FontWeight.bold)),
                    Text('Peak: ${_peakAccel.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.amberInfo)),
                  ]),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: (_accelMag / 30).clamp(0.0, 1.0),
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation(_accelMag > _fallDetector.impactThreshold ? AppColors.danger : AppColors.safe),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Gyroscope ────────────────────────────────────────
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.screen_rotation, color: Color(0xFF9D7FF5), size: 22),
                    const SizedBox(width: 8),
                    const Text('Gyroscope (Tumble Detection)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                    const Spacer(),
                    _LiveBadge(color: const Color(0xFF9D7FF5)),
                  ]),
                  const SizedBox(height: 12),
                  _SensorRow('X', _gyroX, 'rad/s'),
                  _SensorRow('Y', _gyroY, 'rad/s'),
                  _SensorRow('Z', _gyroZ, 'rad/s'),
                  const Divider(height: 20, color: Colors.white24),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Magnitude: ${_gyroMag.toStringAsFixed(2)} rad/s', style: const TextStyle(color: Color(0xFF9D7FF5), fontWeight: FontWeight.bold)),
                    Text('Peak Tumble: ${_peakGyro.toStringAsFixed(2)}', style: const TextStyle(color: Color(0xFF9D7FF5))),
                  ]),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: (_gyroMag / 10).clamp(0.0, 1.0),
                    backgroundColor: Colors.white12,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF9D7FF5)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Active Algorithm Threshold Info ─────────────────────
            GlassCard(
              tint: AppColors.safe.withValues(alpha: 0.08),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Active Multi-Height Fall Algorithm (${_currentSensitivity.name.toUpperCase()}):',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13)),
                  const SizedBox(height: 8),
                  Text('Phase 1 — Free-fall: Accel < ${_fallDetector.freeFallThreshold.toStringAsFixed(1)} m/s² (≥${_fallDetector.freeFallMinMs} ms)',
                      style: const TextStyle(color: AppColors.amberInfo, fontSize: 12)),
                  Text('Phase 2 — Gyro Tumble: Angular speed > ${_fallDetector.gyroTumbleThreshold.toStringAsFixed(1)} rad/s',
                      style: const TextStyle(color: Color(0xFF9D7FF5), fontSize: 12)),
                  Text('Phase 3 — Impact: Spike > ${_fallDetector.impactThreshold.toStringAsFixed(1)} m/s²',
                      style: const TextStyle(color: AppColors.danger, fontSize: 12)),
                  Text('Phase 4 — Stillness: < ${_fallDetector.stillnessThreshold.toStringAsFixed(1)} m/s² for ≥300 ms',
                      style: const TextStyle(color: AppColors.safe, fontSize: 12)),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── OK Button ────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.bgCard,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('OK — Sensors Verified', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final String subText;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _PresetChip({
    required this.label,
    required this.subText,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: isSelected ? color.withValues(alpha: 0.25) : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? color : Colors.white24,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subText,
                style: TextStyle(
                  color: isSelected ? color : Colors.white38,
                  fontSize: 9,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SensorRow extends StatelessWidget {
  final String axis;
  final double value;
  final String unit;

  const _SensorRow(this.axis, this.value, this.unit);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        Text('$axis:', style: const TextStyle(color: AppColors.textSecondary, fontFamily: 'monospace', fontSize: 13)),
        const SizedBox(width: 8),
        Text('${value.toStringAsFixed(3)} $unit',
            style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 13)),
      ]),
    );
  }
}

class _LiveBadge extends StatelessWidget {
  final Color color;
  const _LiveBadge({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text('LIVE', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
