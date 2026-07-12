import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_profile.dart';
import '../services/firestore_service.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _firestoreService = FirestoreService();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  UserProfile? _userProfile;
  UserProfile? get userProfile => _userProfile;

  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => currentUser != null;

  AuthProvider() {
    _auth.authStateChanges().listen((User? user) {
      if (user != null) {
        _loadUserProfile(user.uid);
      } else {
        _userProfile = null;
        notifyListeners();
      }
    });
  }

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> _loadUserProfile(String uid) async {
    _userProfile = await _firestoreService.getUserProfile(uid);
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    if (currentUser != null) {
      await _loadUserProfile(currentUser!.uid);
    }
  }

  Future<String?> login(String email, String password) async {
    setLoading(true);
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'An error occurred during login';
    } finally {
      setLoading(false);
    }
  }

  Future<String?> signUp({
    required String email,
    required String password,
    required String name,
    required String phone,
    int age = 0,
    String bloodGroup = '',
    String medicalConditions = '',
    String allergies = '',
    String medications = '',
    String homeAddress = '',
  }) async {
    setLoading(true);
    try {
      UserCredential credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user != null) {
        UserProfile newProfile = UserProfile(
          uid: credential.user!.uid,
          name: name,
          email: email,
          phone: phone,
          age: age,
          bloodGroup: bloodGroup,
          medicalConditions: medicalConditions,
          allergies: allergies,
          medications: medications,
          homeAddress: homeAddress,
        );
        await _firestoreService.createUserProfile(newProfile);
        _userProfile = newProfile;
      }
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'An error occurred during sign up';
    } finally {
      setLoading(false);
    }
  }

  Future<void> updateProfile(UserProfile profile) async {
    await _firestoreService.updateUserProfile(profile);
    _userProfile = profile;
    notifyListeners();
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}
