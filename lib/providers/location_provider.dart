import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:battery_plus/battery_plus.dart';
import '../services/firestore_service.dart';

class LocationProvider extends ChangeNotifier {
  Position? _currentPosition;
  Position? get currentPosition => _currentPosition;

  bool _isTracking = false;
  bool get isTracking => _isTracking;

  final FirestoreService _firestoreService = FirestoreService();
  final Battery _battery = Battery();

  Future<void> fetchLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Location permissions are denied');
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      return Future.error('Location permissions are permanently denied.');
    }

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    _currentPosition = position;
    notifyListeners();

    // Trigger an immediate upload of status
    _uploadLiveStatus(position);
  }

  void startTracking() {
    if (_isTracking) return;
    _isTracking = true;
    Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Updates when moving 10 meters
      ),
    ).listen((Position position) {
      _currentPosition = position;
      notifyListeners();
      _uploadLiveStatus(position);
    });
  }

  Future<void> _uploadLiveStatus(Position position) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        final batteryLevel = await _battery.batteryLevel;
        final profile = await _firestoreService.getUserProfile(uid);
        if (profile != null) {
          await _firestoreService.updateUserProfile(
            profile.copyWith(
              latitude: position.latitude,
              longitude: position.longitude,
              batteryLevel: batteryLevel,
              lastActive: DateTime.now(),
            ),
          );
        }
      } catch (e) {
        debugPrint('Error uploading live caregiver status: $e');
      }
    }
  }
}
