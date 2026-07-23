import 'package:url_launcher/url_launcher.dart';
import '../models/user_profile.dart';

/// Opens the device's native SMS composer per contact (pre-filled) —
/// true silent sending needs a backend (Cloud Functions + Twilio).
class AlertService {
  Future<bool> sendWhatsAppAlert({required String phone, required String message}) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri.parse('https://api.whatsapp.com/send?phone=$cleanPhone&text=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }

  Future<bool> sendSmsAlert({required String phone, required String message}) async {
    final uri = Uri(scheme: 'sms', path: phone, queryParameters: {'body': message});
    if (await canLaunchUrl(uri)) return launchUrl(uri);
    return false;
  }

  Future<void> alertAllContacts({required List<EmergencyContact> contacts, required String message}) async {
    for (final contact in contacts) {
      await sendSmsAlert(phone: contact.phone, message: message);
    }
  }

  String buildAlertMessage({
    required UserProfile profile,
    required String emergencyType,
    required double? lat,
    required double? lng,
    required DateTime time,
  }) {
    final locationLine =
        (lat != null && lng != null) ? 'Location: https://maps.google.com/?q=$lat,$lng' : 'Location: unavailable';
    return 'LifeLine 360 ALERT\n${profile.name} may need help ($emergencyType).\n'
        'Blood group: ${profile.bloodGroup.isEmpty ? "unknown" : profile.bloodGroup}\n$locationLine\n'
        'Time: ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  /// Deterministic template — swap for a real Anthropic API call from your
  /// backend if you want a genuinely generated narrative summary.
  String buildAiSummary({required UserProfile profile, required String emergencyType}) {
    final b = StringBuffer();
    b.writeln('Emergency type: $emergencyType');
    b.writeln('Name: ${profile.name}');
    if (profile.age > 0) b.writeln('Age: ${profile.age}');
    if (profile.bloodGroup.isNotEmpty) b.writeln('Blood group: ${profile.bloodGroup}');
    if (profile.conditions.isNotEmpty) b.writeln('Known conditions: ${profile.conditions}');
    if (profile.allergies.isNotEmpty) b.writeln('Allergies: ${profile.allergies}');
    if (profile.medications.isNotEmpty) b.writeln('Current medications: ${profile.medications}');
    return b.toString().trim();
  }
}
