import 'package:cloud_firestore/cloud_firestore.dart';

class EmergencyContact {
  final String name;
  final String phone;
  final String relation;

  EmergencyContact({required this.name, required this.phone, required this.relation});

  Map<String, dynamic> toJson() => {'name': name, 'phone': phone, 'relation': relation};

  factory EmergencyContact.fromJson(Map<String, dynamic> json) => EmergencyContact(
        name: json['name'] ?? '', phone: json['phone'] ?? '', relation: json['relation'] ?? '');
}

class UserProfile {
  final String name;
  final int age;
  final String bloodGroup;
  final String allergies;
  final String conditions;
  final String medications;
  final List<EmergencyContact> contacts;

  // Compatibility fields for Firestore/AuthProvider/CaregiverHub
  final String uid;
  final String email;
  final String phone;
  final String homeAddress;
  final String photoUrl;
  final String? createdAt;
  final bool isEmergency;
  final int batteryLevel;
  final DateTime? lastActive;
  final double latitude;
  final double longitude;

  UserProfile({
    required this.name,
    required this.age,
    required this.bloodGroup,
    required this.allergies,
    String? conditions,
    String? medicalConditions,
    required this.medications,
    this.contacts = const [],
    this.uid = '',
    this.email = '',
    this.phone = '',
    this.homeAddress = '',
    this.photoUrl = '',
    this.createdAt,
    this.isEmergency = false,
    this.batteryLevel = 100,
    this.lastActive,
    this.latitude = 0.0,
    this.longitude = 0.0,
  }) : conditions = conditions ?? medicalConditions ?? '';

  String get medicalConditions => conditions;
  String get emergencyContactName => contacts.isNotEmpty ? contacts.first.name : 'Primary Relative';
  String get emergencyPhone => contacts.isNotEmpty ? contacts.first.phone : (phone.isNotEmpty ? phone : 'Not specified');

  UserProfile copyWith({
    String? name,
    int? age,
    String? bloodGroup,
    String? allergies,
    String? conditions,
    String? medicalConditions,
    String? medications,
    List<EmergencyContact>? contacts,
    String? uid,
    String? email,
    String? phone,
    String? homeAddress,
    String? photoUrl,
    String? createdAt,
    bool? isEmergency,
    int? batteryLevel,
    DateTime? lastActive,
    double? latitude,
    double? longitude,
  }) {
    return UserProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      allergies: allergies ?? this.allergies,
      conditions: conditions ?? medicalConditions ?? this.conditions,
      medications: medications ?? this.medications,
      contacts: contacts ?? this.contacts,
      uid: uid ?? this.uid,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      homeAddress: homeAddress ?? this.homeAddress,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
      isEmergency: isEmergency ?? this.isEmergency,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      lastActive: lastActive ?? this.lastActive,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'age': age,
        'bloodGroup': bloodGroup,
        'allergies': allergies,
        'medicalConditions': conditions,
        'medications': medications,
        'contacts': contacts.map((c) => c.toJson()).toList(),
        'uid': uid,
        'email': email,
        'phone': phone,
        'homeAddress': homeAddress,
        'photoUrl': photoUrl,
        'createdAt': createdAt,
        'isEmergency': isEmergency,
        'batteryLevel': batteryLevel,
        'lastActive': lastActive?.toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
      };

  Map<String, dynamic> toJson() => toMap();

  factory UserProfile.fromMap(Map<String, dynamic> map, String docId) => UserProfile(
        uid: docId,
        name: map['name'] ?? '',
        age: map['age'] ?? 0,
        bloodGroup: map['bloodGroup'] ?? '',
        allergies: map['allergies'] ?? '',
        conditions: map['medicalConditions'] ?? map['conditions'] ?? '',
        medications: map['medications'] ?? '',
        contacts: (map['contacts'] as List<dynamic>? ?? [])
            .map((c) => EmergencyContact.fromJson(c as Map<String, dynamic>))
            .toList(),
        email: map['email'] ?? '',
        phone: map['phone'] ?? '',
        homeAddress: map['homeAddress'] ?? '',
        photoUrl: map['photoUrl'] ?? '',
        createdAt: _parseTimestampToString(map['createdAt']),
        isEmergency: map['isEmergency'] ?? false,
        batteryLevel: map['batteryLevel'] ?? 100,
        lastActive: _parseTimestamp(map['lastActive']),
        latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      );

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      UserProfile.fromMap(json, json['uid'] ?? '');

  static UserProfile empty() => UserProfile(
        name: '',
        age: 0,
        bloodGroup: '',
        allergies: '',
        conditions: '',
        medications: '',
        contacts: [],
        uid: '',
        email: '',
        phone: '',
        homeAddress: '',
        photoUrl: '',
      );
}

/// Safely converts a Firestore Timestamp, String, or null → DateTime?
DateTime? _parseTimestamp(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value);
  return null;
}

/// Safely converts a Firestore Timestamp, String, or null → String?
String? _parseTimestampToString(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate().toIso8601String();
  return value.toString();
}
