class Incident {
  final DateTime timestamp;
  final String type; // 'manual' | 'voice' | 'fall_detected'
  final double? latitude;
  final double? longitude;
  final List<String> contactsNotified;
  final String aiSummary;
  final String resolutionStatus; // 'resolved' | 'cancelled' | 'ongoing'

  Incident({
    required this.timestamp,
    required this.type,
    required this.latitude,
    required this.longitude,
    required this.contactsNotified,
    required this.aiSummary,
    required this.resolutionStatus,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(), 'type': type,
        'latitude': latitude, 'longitude': longitude,
        'contactsNotified': contactsNotified, 'aiSummary': aiSummary,
        'resolutionStatus': resolutionStatus,
      };

  factory Incident.fromJson(Map<String, dynamic> json) => Incident(
        timestamp: DateTime.parse(json['timestamp']),
        type: json['type'] ?? 'manual',
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        contactsNotified: List<String>.from(json['contactsNotified'] ?? []),
        aiSummary: json['aiSummary'] ?? '',
        resolutionStatus: json['resolutionStatus'] ?? 'resolved',
      );
}
