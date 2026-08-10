import 'dart:async';
import 'package:flutter/material.dart';
import '../models/medical_id.dart';
import '../models/user_profile.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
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
  MedicalID _medicalId = MedicalID();

  @override
  void initState() {
    super.initState();
    StorageService().loadMedicalID().then((id) {
      if (mounted) setState(() => _medicalId = id);
    });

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

  void _showMedicalIdSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgDeep,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.medical_services_rounded, color: AppColors.danger, size: 24),
                  const SizedBox(width: 10),
                  const Text('Emergency Medical ID', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(color: Colors.white24),
              const SizedBox(height: 8),
              _MedicalRow(label: 'Name', value: widget.profile.name.isNotEmpty ? widget.profile.name : 'User'),
              _MedicalRow(label: 'Blood Type', value: _medicalId.bloodType.isNotEmpty ? _medicalId.bloodType : widget.profile.bloodGroup),
              _MedicalRow(label: 'Allergies', value: _medicalId.allergies.isNotEmpty ? _medicalId.allergies : widget.profile.allergies),
              _MedicalRow(label: 'Conditions', value: _medicalId.medicalConditions.isNotEmpty ? _medicalId.medicalConditions : widget.profile.conditions),
              _MedicalRow(label: 'Medications', value: _medicalId.medications.isNotEmpty ? _medicalId.medications : widget.profile.medications),
              _MedicalRow(label: 'Emergency Contact', value: '${widget.profile.emergencyPhone} (${widget.profile.emergencyContactName})'),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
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
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 36),
                      const SizedBox(width: 8),
                      Text('ALARM SOUNDING', style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Emergency Fall Detected', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(_labelFor(widget.emergencyType), style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 32),

                  // ── Circular Countdown Timer ───────────────────────
                  SizedBox(
                    width: 190, height: 190,
                    child: Stack(alignment: Alignment.center, children: [
                      SizedBox(
                        width: 190, height: 190,
                        child: CircularProgressIndicator(
                          value: progress, strokeWidth: 8, backgroundColor: Colors.white24,
                          valueColor: const AlwaysStoppedAnimation(Colors.white),
                        ),
                      ),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('$_secondsLeft', style: const TextStyle(color: Colors.white, fontSize: 60, fontWeight: FontWeight.w900)),
                          const Text('SECONDS', style: TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1)),
                        ],
                      ),
                    ]),
                  ),
                  const SizedBox(height: 28),
                  const Text("Notifying emergency contacts & sharing live location if not cancelled",
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 24),

                  // ── Primary Action: I'm OK / Cancel ─────────────────
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _cancel,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.danger,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 4,
                      ),
                      icon: const Icon(Icons.check_circle, size: 24),
                      label: const Text("I'm Safe — Cancel Alert", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── Secondary Action: Medical ID sheet ───────────────
                  OutlinedButton.icon(
                    onPressed: _showMedicalIdSheet,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white38),
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.medical_information, size: 18),
                    label: const Text('View Emergency Medical ID', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _labelFor(String type) {
    switch (type) {
      case 'fall_detected': return 'Multi-height fall algorithm triggered';
      case 'voice': return 'Triggered by voice command';
      default: return 'Manual SOS triggered';
    }
  }
}

class _MedicalRow extends StatelessWidget {
  final String label;
  final String value;

  const _MedicalRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? 'Not set' : value,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

