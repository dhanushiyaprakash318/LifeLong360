import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart';
import '../models/contact.dart';

class SmsService {
  /// Send an SOS SMS to all emergency contacts.
  Future<void> sendSosAlerts({
    required List<EmergencyContact> contacts,
    required String userName,
    required double lat,
    required double lng,
    required String address,
    required String bloodGroup,
    required String medicalConditions,
  }) async {
    final mapsLink = 'https://maps.google.com/?q=$lat,$lng';
    final message = '🆘 EMERGENCY ALERT\n\n'
        '$userName may be in danger and needs help!\n\n'
        '📍 Location: $address\n'
        '🗺️ Live Location: $mapsLink\n\n'
        '🩸 Blood Group: ${bloodGroup.isNotEmpty ? bloodGroup : "Unknown"}\n'
        '🏥 Medical Conditions: ${medicalConditions.isNotEmpty ? medicalConditions : "None"}\n\n'
        'Please contact immediately or call emergency services.';

    for (final contact in contacts) {
      await _sendSms(contact.phone, message);
    }
  }

  Future<void> _sendSms(String phoneNumber, String message) async {
    // Clean phone number
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'\s+'), '').trim();
    final encodedMessage = Uri.encodeComponent(message);
    final uri = Uri.parse('sms:$cleanPhone?body=$encodedMessage');

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        debugPrint('Cannot launch SMS for $cleanPhone');
      }
    } catch (e) {
      debugPrint('SMS error for $cleanPhone: $e');
    }
  }

  /// Build the alert message string (for display in the app).
  static String buildAlertMessage({
    required String userName,
    required double lat,
    required double lng,
    required String address,
    required String bloodGroup,
    required String medicalConditions,
  }) {
    final mapsLink = 'https://maps.google.com/?q=$lat,$lng';
    return '🆘 EMERGENCY ALERT\n\n'
        '$userName may be in danger and needs help!\n\n'
        '📍 Location: $address\n'
        '🗺️ $mapsLink\n\n'
        '🩸 Blood Group: ${bloodGroup.isNotEmpty ? bloodGroup : "Unknown"}\n'
        '🏥 Medical Conditions: ${medicalConditions.isNotEmpty ? medicalConditions : "None"}\n\n'
        'Please contact immediately.';
  }
}
