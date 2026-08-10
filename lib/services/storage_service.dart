import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/incident.dart';
import '../models/medical_id.dart';
import '../models/medication.dart';
import '../models/user_profile.dart';
import 'fall_detection_service.dart';

/// Local-only storage helper. Can be swapped with Firestore if needed.
class StorageService {
  static const _profileKey = 'lifeline_profile';
  static const _historyKey = 'lifeline_incident_history';
  static const _medicalIdKey = 'lifeline_medical_id';
  static const _sensitivityKey = 'lifeline_fall_sensitivity';
  static const _medicationsKey = 'lifeline_medications';

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  Future<UserProfile?> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);
    if (raw == null) return null;
    return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveMedicalID(MedicalID medicalId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_medicalIdKey, medicalId.toJson());
  }

  Future<MedicalID> loadMedicalID() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_medicalIdKey);
    if (raw == null) return MedicalID();
    return MedicalID.fromJson(raw);
  }

  Future<void> saveSensitivity(FallSensitivity sensitivity) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sensitivityKey, sensitivity.name);
  }

  Future<FallSensitivity> loadSensitivity() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sensitivityKey);
    if (raw == null) return FallSensitivity.standard;
    return FallSensitivity.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => FallSensitivity.standard,
    );
  }

  Future<void> addIncident(Incident incident) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await loadIncidents();
    list.insert(0, incident);
    await prefs.setString(_historyKey, jsonEncode(list.map((i) => i.toJson()).toList()));
  }

  Future<List<Incident>> loadIncidents() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List<dynamic>).map((e) => Incident.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> saveMedications(List<Medication> medications) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_medicationsKey, Medication.listToJson(medications));
  }

  Future<List<Medication>> loadMedications() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_medicationsKey);
    if (raw == null) return [];
    return Medication.listFromJson(raw);
  }
}

