import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String bloodGroup;
  final String allergies;
  final String medicalConditions;
  final String medications;
  final int age;
  final String homeAddress;
  final String photoUrl;
  final DateTime? createdAt;
  final int batteryLevel;
  final double latitude;
  final double longitude;
  final bool isEmergency;
  final DateTime? lastActive;

  UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    this.bloodGroup = '',
    this.allergies = '',
    this.medicalConditions = '',
    this.medications = '',
    this.age = 0,
    this.homeAddress = '',
    this.photoUrl = '',
    this.createdAt,
    this.batteryLevel = 100,
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.isEmergency = false,
    this.lastActive,
  });

  factory UserProfile.fromMap(Map<String, dynamic> data, String documentId) {
    return UserProfile(
      uid: documentId,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      bloodGroup: data['bloodGroup'] ?? '',
      allergies: data['allergies'] ?? '',
      medicalConditions: data['medicalConditions'] ?? '',
      medications: data['medications'] ?? '',
      age: (data['age'] ?? 0) as int,
      homeAddress: data['homeAddress'] ?? '',
      photoUrl: data['photoUrl'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      batteryLevel: (data['batteryLevel'] ?? 100) as int,
      latitude: (data['latitude'] ?? 0.0) as double,
      longitude: (data['longitude'] ?? 0.0) as double,
      isEmergency: data['isEmergency'] ?? false,
      lastActive: (data['lastActive'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'bloodGroup': bloodGroup,
      'allergies': allergies,
      'medicalConditions': medicalConditions,
      'medications': medications,
      'age': age,
      'homeAddress': homeAddress,
      'photoUrl': photoUrl,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'batteryLevel': batteryLevel,
      'latitude': latitude,
      'longitude': longitude,
      'isEmergency': isEmergency,
      'lastActive': lastActive != null
          ? Timestamp.fromDate(lastActive!)
          : null,
    };
  }

  UserProfile copyWith({
    String? name,
    String? email,
    String? phone,
    String? bloodGroup,
    String? allergies,
    String? medicalConditions,
    String? medications,
    int? age,
    String? homeAddress,
    String? photoUrl,
    DateTime? createdAt,
    int? batteryLevel,
    double? latitude,
    double? longitude,
    bool? isEmergency,
    DateTime? lastActive,
  }) {
    return UserProfile(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      allergies: allergies ?? this.allergies,
      medicalConditions: medicalConditions ?? this.medicalConditions,
      medications: medications ?? this.medications,
      age: age ?? this.age,
      homeAddress: homeAddress ?? this.homeAddress,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isEmergency: isEmergency ?? this.isEmergency,
      lastActive: lastActive ?? this.lastActive,
    );
  }
}
