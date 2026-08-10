import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/speech_service.dart';
import '../services/sms_service.dart';
import '../services/notification_service.dart';
import '../services/firestore_service.dart';
import '../services/alert_service.dart';
import '../models/incident_log.dart';
import '../models/contact.dart';
import '../models/user_profile.dart' hide EmergencyContact;

enum SosState { idle, countdown, active, cancelled }

class SosProvider extends ChangeNotifier {
  final SpeechService _speechService = SpeechService();
  final SmsService _smsService = SmsService();
  final NotificationService _notificationService = NotificationService();
  final FirestoreService _firestoreService = FirestoreService();
  final AlertService _alertService = AlertService();

  SosState _state = SosState.idle;
  SosState get state => _state;

  bool get isSosActive => _state == SosState.active;
  bool get isCountdown => _state == SosState.countdown;

  bool _isListening = false;
  bool get isListening => _isListening;

  int _countdownSeconds = 10;
  int get countdownSeconds => _countdownSeconds;

  Timer? _countdownTimer;

  double? _lat;
  double? _lng;
  String _address = '';
  double? get lat => _lat;
  double? get lng => _lng;
  String get address => _address;

  String _triggerType = 'sos_button';
  DateTime? _sosStartTime;

  List<EmergencyContact> _contactsNotified = [];
  List<EmergencyContact> get contactsNotified => _contactsNotified;

  // ─── Voice Listening ────────────────────────────────────────────────────────

  Future<void> toggleVoiceListening() async {
    if (_isListening) {
      await _speechService.stopListening();
      _isListening = false;
    } else {
      bool initialized = await _speechService.initialize();
      if (initialized) {
        _isListening = true;
        _speechService.startListening((text) {
          final lower = text.toLowerCase();
          if (lower.contains('help') ||
              lower.contains('help me') ||
              lower.contains('emergency') ||
              lower.contains('ambulance') ||
              lower.contains('danger') ||
              lower.contains('save me') ||
              lower.contains('call emergency') ||
              lower.contains('accident') ||
              lower.contains('sos')) {
            startCountdown(triggerType: 'voice');
          }
        });
      }
    }
    notifyListeners();
  }

  // ─── SOS / Countdown flow ───────────────────────────────────────────────────

  void startCountdown({String triggerType = 'sos_button'}) {
    if (_state != SosState.idle) return;
    _triggerType = triggerType;
    _state = SosState.countdown;
    _countdownSeconds = 10;
    _sosStartTime = DateTime.now();
    notifyListeners();

    // Show initial notification
    _notificationService.showCountdownNotification(_countdownSeconds);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _countdownSeconds--;
      notifyListeners();
      _notificationService.showCountdownNotification(_countdownSeconds);
      if (_countdownSeconds <= 0) {
        timer.cancel();
        _confirmEmergency();
      }
    });
  }

  void cancelCountdown() {
    _countdownTimer?.cancel();
    _state = SosState.idle;
    _countdownSeconds = 10;
    notifyListeners();
    _notificationService.cancelAll();
  }

  Future<void> _confirmEmergency() async {
    _state = SosState.active;
    notifyListeners();

    final uid = FirebaseAuth.instance.currentUser?.uid;
    UserProfile? profile;
    if (uid != null) {
      profile = await _firestoreService.getUserProfile(uid);
    }

    // Fetch location
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      _lat = position.latitude;
      _lng = position.longitude;

      if (uid != null && profile != null) {
        final updated = profile.copyWith(
          isEmergency: true,
          latitude: _lat,
          longitude: _lng,
        );
        await _firestoreService.updateUserProfile(updated);
      }

      // Reverse geocode — not supported on web
      if (!kIsWeb) {
        try {
          final placemarks =
              await placemarkFromCoordinates(_lat!, _lng!);
          if (placemarks.isNotEmpty) {
            final p = placemarks.first;
            _address = [
              p.name,
              p.street,
              p.subLocality,
              p.locality,
            ].where((e) => e != null && e.isNotEmpty).join(', ');
          }
        } catch (_) {
          _address = 'Lat: ${_lat!.toStringAsFixed(4)}, Lng: ${_lng!.toStringAsFixed(4)}';
        }
      } else {
        _address = 'Lat: ${_lat!.toStringAsFixed(4)}, Lng: ${_lng!.toStringAsFixed(4)}';
      }
      notifyListeners();

      // Trigger automatic alerts
      if (uid != null && profile != null) {
        await sendAlerts(uid: uid, profile: profile);
      }
    } catch (e) {
      debugPrint('Location error during SOS: $e');
      // Even without location, proceed to alert state
      notifyListeners();
    }
  }

  Future<void> triggerSos() async {
    startCountdown(triggerType: 'sos_button');
  }

  void triggerFallDetection() {
    if (_state != SosState.idle) return;
    startCountdown(triggerType: 'fall_detection');
  }

  Future<void> sendAlerts({
    required String uid,
    required UserProfile profile,
  }) async {
    if (_state != SosState.active) return;
    // Use 0,0 as fallback if location unavailable
    final lat = _lat ?? 0.0;
    final lng = _lng ?? 0.0;

    // Load contacts
    _contactsNotified = await _firestoreService.getContacts(uid);
    notifyListeners();

    final responseTime = _sosStartTime != null
        ? DateTime.now().difference(_sosStartTime!).inSeconds
        : 0;

    // Send notification
    await _notificationService.showSosNotification(
      userName: profile.name,
      lat: lat,
      lng: lng,
      address: _address.isNotEmpty ? _address : 'Location unavailable',
    );

    // Send SMS with location to each contact
    await _smsService.sendSosAlerts(
      contacts: _contactsNotified,
      userName: profile.name,
      lat: lat,
      lng: lng,
      address: _address.isNotEmpty ? _address : 'Location unavailable',
      bloodGroup: profile.bloodGroup,
      medicalConditions: profile.medicalConditions,
    );

    // Place phone call to primary emergency contact
    // (SMS was already sent above — no locationMessage needed here)
    if (_contactsNotified.isNotEmpty && _contactsNotified.first.phone.isNotEmpty) {
      await _alertService.makeEmergencyCall(_contactsNotified.first.phone);
    }

    // Log incident
    final incident = IncidentLog(
      id: '',
      timestamp: _sosStartTime ?? DateTime.now(),
      latitude: lat,
      longitude: lng,
      address: _address.isNotEmpty ? _address : 'Location unavailable',
      triggerType: _triggerType,
      responseTimeSeconds: responseTime,
      contactsNotified:
          _contactsNotified.map((c) => c.name).toList(),
      resolved: false,
    );
    await _firestoreService.logIncident(uid, incident);
  }

  void cancelSos() {
    _countdownTimer?.cancel();
    _state = SosState.idle;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _firestoreService.getUserProfile(uid).then((profile) {
        if (profile != null) {
          _firestoreService.updateUserProfile(profile.copyWith(isEmergency: false));
        }
      });
    }

    _lat = null;
    _lng = null;
    _address = '';
    _contactsNotified = [];
    _countdownSeconds = 10;
    notifyListeners();
    _notificationService.cancelAll();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
}
