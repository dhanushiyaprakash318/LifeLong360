import 'dart:convert';

class MedicalID {
  final String bloodType;
  final String allergies;
  final String medicalConditions;
  final String medications;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final String emergencyNotes;

  MedicalID({
    this.bloodType = 'O+',
    this.allergies = 'None',
    this.medicalConditions = 'None',
    this.medications = 'None',
    this.emergencyContactName = 'Emergency Contact',
    this.emergencyContactPhone = '',
    this.emergencyNotes = 'In case of fall, contact primary relative.',
  });

  Map<String, dynamic> toMap() {
    return {
      'bloodType': bloodType,
      'allergies': allergies,
      'medicalConditions': medicalConditions,
      'medications': medications,
      'emergencyContactName': emergencyContactName,
      'emergencyContactPhone': emergencyContactPhone,
      'emergencyNotes': emergencyNotes,
    };
  }

  factory MedicalID.fromMap(Map<String, dynamic> map) {
    return MedicalID(
      bloodType: map['bloodType'] ?? 'O+',
      allergies: map['allergies'] ?? 'None',
      medicalConditions: map['medicalConditions'] ?? 'None',
      medications: map['medications'] ?? 'None',
      emergencyContactName: map['emergencyContactName'] ?? 'Emergency Contact',
      emergencyContactPhone: map['emergencyContactPhone'] ?? '',
      emergencyNotes: map['emergencyNotes'] ?? 'In case of fall, contact primary relative.',
    );
  }

  String toJson() => json.encode(toMap());

  factory MedicalID.fromJson(String source) =>
      MedicalID.fromMap(json.decode(source) as Map<String, dynamic>);
}
