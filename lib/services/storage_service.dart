import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/incident.dart';
import '../models/user_profile.dart';

/// Local-only for now. Since you already have Firebase, swap the bodies of
/// these methods for Firestore reads/writes keyed by FirebaseAuth.instance
/// .currentUser!.uid whenever you want cross-device sync — the method
/// signatures below don't need to change.
class StorageService {
  static const _profileKey = 'lifeline_profile';
  static const _historyKey = 'lifeline_incident_history';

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
}
