import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_profile.dart' hide EmergencyContact;
import '../models/contact.dart';
import '../models/incident_log.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── User Profile ────────────────────────────────────────────────────────────

  Future<void> createUserProfile(UserProfile profile) async {
    await _db.collection('users').doc(profile.uid).set(profile.toMap());
  }

  Future<UserProfile?> getUserProfile(String uid) async {
    var doc = await _db.collection('users').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return UserProfile.fromMap(doc.data()!, doc.id);
    }
    return null;
  }

  Future<void> updateUserProfile(UserProfile profile) async {
    await _db.collection('users').doc(profile.uid).update(profile.toMap());
  }

  // ─── Emergency Contacts ───────────────────────────────────────────────────────

  Stream<List<EmergencyContact>> getContactsStream(String uid) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('contacts')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => EmergencyContact.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<List<EmergencyContact>> getContacts(String uid) async {
    final snapshot = await _db
        .collection('users')
        .doc(uid)
        .collection('contacts')
        .get();
    return snapshot.docs
        .map((doc) => EmergencyContact.fromMap(doc.data(), doc.id))
        .toList();
  }

  Future<void> addContact(String uid, EmergencyContact contact) async {
    await _db
        .collection('users')
        .doc(uid)
        .collection('contacts')
        .add(contact.toMap());
  }

  Future<void> updateContact(String uid, EmergencyContact contact) async {
    await _db
        .collection('users')
        .doc(uid)
        .collection('contacts')
        .doc(contact.id)
        .update(contact.toMap());
  }

  Future<void> deleteContact(String uid, String contactId) async {
    await _db
        .collection('users')
        .doc(uid)
        .collection('contacts')
        .doc(contactId)
        .delete();
  }

  // ─── Incident Logs ────────────────────────────────────────────────────────────

  Future<void> logIncident(String uid, IncidentLog incident) async {
    await _db
        .collection('users')
        .doc(uid)
        .collection('incidents')
        .add(incident.toMap());
  }

  Stream<List<IncidentLog>> getIncidentsStream(String uid) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('incidents')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => IncidentLog.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<List<IncidentLog>> getIncidents(String uid) async {
    final snapshot = await _db
        .collection('users')
        .doc(uid)
        .collection('incidents')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .get();
    return snapshot.docs
        .map((doc) => IncidentLog.fromMap(doc.data(), doc.id))
        .toList();
  }

  // ─── Caregiver Operations ─────────────────────────────────────────────────────

  Stream<List<UserProfile>> getMonitoredPatientsStream(String caregiverUid) {
    return _db
        .collection('users')
        .doc(caregiverUid)
        .collection('monitored_patients')
        .snapshots()
        .asyncMap((snapshot) async {
      final List<UserProfile> list = [];
      for (final doc in snapshot.docs) {
        final patientId = doc.id;
        final pDoc = await _db.collection('users').doc(patientId).get();
        if (pDoc.exists && pDoc.data() != null) {
          list.add(UserProfile.fromMap(pDoc.data()!, pDoc.id));
        }
      }
      return list;
    });
  }

  Future<bool> addPatientByEmail(String caregiverUid, String email) async {
    final query = await _db.collection('users').where('email', isEqualTo: email).get();
    if (query.docs.isEmpty) return false;
    final patientDoc = query.docs.first;
    await _db
        .collection('users')
        .doc(caregiverUid)
        .collection('monitored_patients')
        .doc(patientDoc.id)
        .set({
      'linkedAt': FieldValue.serverTimestamp(),
      'email': email,
    });
    return true;
  }

  Future<void> removePatient(String caregiverUid, String patientUid) async {
    await _db
        .collection('users')
        .doc(caregiverUid)
        .collection('monitored_patients')
        .doc(patientUid)
        .delete();
  }
}
