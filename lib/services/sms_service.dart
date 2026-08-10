import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';
import '../models/contact.dart';

class SmsService {
  static const MethodChannel _smsChannel =
      MethodChannel('com.example.lifeline360/sms');

  // ─── Public API ─────────────────────────────────────────────────────────────

  /// Send SOS alerts (SMS) to every contact in [contacts].
  Future<void> sendSosAlerts({
    required List<EmergencyContact> contacts,
    required String userName,
    required double lat,
    required double lng,
    required String address,
    required String bloodGroup,
    required String medicalConditions,
  }) async {
    if (contacts.isEmpty) {
      debugPrint('SmsService: no contacts to notify');
      return;
    }

    final message = _buildSosMessage(
      userName: userName,
      lat: lat,
      lng: lng,
      address: address,
      bloodGroup: bloodGroup,
      medicalConditions: medicalConditions,
    );

    // Request SEND_SMS permission once before the loop
    final granted = await _ensureSmsPermission();
    if (!granted) {
      debugPrint('SmsService: SEND_SMS permission not granted – skipping SMS');
      return;
    }

    for (final contact in contacts) {
      await _sendSms(contact.phone, message);
    }
  }

  /// Send a single direct SMS (used externally when needed).
  Future<void> sendDirectSms(String phoneNumber, String message) async {
    final granted = await _ensureSmsPermission();
    if (!granted) {
      debugPrint('SmsService.sendDirectSms: permission denied for $phoneNumber');
      return;
    }
    await _sendSms(phoneNumber, message);
  }

  // ─── Static helpers ─────────────────────────────────────────────────────────

  /// Build the SMS body string (also used for display in the UI).
  static String buildAlertMessage({
    required String userName,
    required double lat,
    required double lng,
    required String address,
    required String bloodGroup,
    required String medicalConditions,
  }) {
    return _buildSosMessage(
      userName: userName,
      lat: lat,
      lng: lng,
      address: address,
      bloodGroup: bloodGroup,
      medicalConditions: medicalConditions,
    );
  }

  // ─── Private helpers ────────────────────────────────────────────────────────

  static String _buildSosMessage({
    required String userName,
    required double lat,
    required double lng,
    required String address,
    required String bloodGroup,
    required String medicalConditions,
  }) {
    final mapsLink = 'https://maps.google.com/?q=$lat,$lng';
    return 'EMERGENCY ALERT\n\n'
        '$userName may be in danger and needs help!\n\n'
        'Location: $address\n'
        'Map: $mapsLink\n\n'
        'Blood Group: ${bloodGroup.isNotEmpty ? bloodGroup : "Unknown"}\n'
        'Medical Conditions: ${medicalConditions.isNotEmpty ? medicalConditions : "None"}\n\n'
        'Please contact immediately or call emergency services.';
  }

  /// Checks and (if needed) requests SEND_SMS permission.
  /// Returns true only when permission is definitively granted.
  Future<bool> _ensureSmsPermission() async {
    var status = await Permission.sms.status;
    if (status.isGranted) return true;
    if (status.isDenied) {
      status = await Permission.sms.request();
    }
    return status.isGranted;
  }

  /// Sends a single SMS via the native Kotlin MethodChannel (SmsManager).
  /// Logs success / failure clearly so the cause is visible in logcat.
  Future<void> _sendSms(String phoneNumber, String message) async {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '').trim();
    if (cleanPhone.isEmpty) {
      debugPrint('SmsService: empty phone number, skipping');
      return;
    }

    try {
      final bool? sent = await _smsChannel
          .invokeMethod<bool>('sendDirectSms', {
        'phone': cleanPhone,
        'message': message,
      }).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          debugPrint('SmsService: MethodChannel timeout for $cleanPhone');
          return false;
        },
      );

      if (sent == true) {
        debugPrint('SmsService: ✅ SMS sent to $cleanPhone');
      } else {
        debugPrint('SmsService: MethodChannel returned false for $cleanPhone');
      }
    } on PlatformException catch (e) {
      debugPrint(
          'SmsService: PlatformException for $cleanPhone — ${e.code}: ${e.message}');
    } catch (e) {
      debugPrint('SmsService: unexpected error for $cleanPhone — $e');
    }
  }
}
