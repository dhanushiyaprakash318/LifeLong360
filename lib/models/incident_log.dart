import 'package:cloud_firestore/cloud_firestore.dart';

class IncidentLog {
  final String id;
  final DateTime timestamp;
  final double latitude;
  final double longitude;
  final String address;
  final String triggerType; // 'sos_button' | 'voice' | 'fall_detection'
  final int responseTimeSeconds;
  final List<String> contactsNotified;
  final bool resolved;

  IncidentLog({
    required this.id,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    this.address = '',
    required this.triggerType,
    this.responseTimeSeconds = 0,
    this.contactsNotified = const [],
    this.resolved = false,
  });

  factory IncidentLog.fromMap(Map<String, dynamic> data, String docId) {
    return IncidentLog(
      id: docId,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      latitude: (data['latitude'] ?? 0.0).toDouble(),
      longitude: (data['longitude'] ?? 0.0).toDouble(),
      address: data['address'] ?? '',
      triggerType: data['triggerType'] ?? 'unknown',
      responseTimeSeconds: (data['responseTimeSeconds'] ?? 0) as int,
      contactsNotified: List<String>.from(data['contactsNotified'] ?? []),
      resolved: data['resolved'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'timestamp': Timestamp.fromDate(timestamp),
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'triggerType': triggerType,
      'responseTimeSeconds': responseTimeSeconds,
      'contactsNotified': contactsNotified,
      'resolved': resolved,
    };
  }

  String get triggerLabel {
    switch (triggerType) {
      case 'sos_button':
        return '🆘 SOS Button';
      case 'voice':
        return '🎤 Voice Activation';
      case 'fall_detection':
        return '📉 Fall Detected';
      default:
        return '⚠️ Emergency';
    }
  }
}
