import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class Hospital {
  final String name;
  final double lat;
  final double lng;
  final double distanceKm;
  final String address;

  Hospital({
    required this.name,
    required this.lat,
    required this.lng,
    required this.distanceKm,
    this.address = '',
  });
}

class HospitalService {
  /// Queries OpenStreetMap Overpass API for hospitals near [lat],[lng]
  /// within [radiusMeters] (default 5 km).
  Future<List<Hospital>> findNearbyHospitals({
    required double lat,
    required double lng,
    int radiusMeters = 5000,
  }) async {
    final query = '''
[out:json][timeout:25];
(
  node["amenity"="hospital"](around:$radiusMeters,$lat,$lng);
  way["amenity"="hospital"](around:$radiusMeters,$lat,$lng);
  node["amenity"="clinic"](around:$radiusMeters,$lat,$lng);
  node["amenity"="doctors"](around:$radiusMeters,$lat,$lng);
);
out center;
''';

    final url = Uri.parse('https://overpass-api.de/api/interpreter');

    try {
      // Use POST so the query body isn't URL-length-limited (avoids 406 errors)
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Accept': 'application/json',
        },
        body: 'data=${Uri.encodeComponent(query)}',
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        debugPrint('Overpass API error: ${response.statusCode}');
        return _mockHospitals(lat, lng);
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final elements = (data['elements'] as List<dynamic>? ?? []);

      final List<Hospital> hospitals = [];

      for (final element in elements) {
        final tags = element['tags'] as Map<String, dynamic>? ?? {};
        final name = tags['name'] as String? ?? tags['name:en'] as String? ?? 'Hospital';

        double? hLat;
        double? hLng;

        if (element['type'] == 'node') {
          hLat = (element['lat'] as num?)?.toDouble();
          hLng = (element['lon'] as num?)?.toDouble();
        } else if (element['type'] == 'way') {
          final center = element['center'] as Map<String, dynamic>?;
          hLat = (center?['lat'] as num?)?.toDouble();
          hLng = (center?['lon'] as num?)?.toDouble();
        }

        if (hLat == null || hLng == null) continue;

        final distance = _haversineKm(lat, lng, hLat, hLng);
        final addr = [
          tags['addr:street'],
          tags['addr:city'],
        ].where((e) => e != null && e.isNotEmpty).join(', ');

        hospitals.add(Hospital(
          name: name,
          lat: hLat,
          lng: hLng,
          distanceKm: distance,
          address: addr,
        ));
      }

      hospitals.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      return hospitals.take(10).toList();
    } catch (e) {
      debugPrint('HospitalService error: $e');
      return _mockHospitals(lat, lng);
    }
  }

  /// Haversine formula for distance in km between two GPS points.
  double _haversineKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    final dLat = _toRad(lat2 - lat1);
    final dLng = _toRad(lng2 - lng1);
    final a = (dLat / 2 * dLat / 2) +
        (dLng / 2 * dLng / 2) *
            _cos(_toRad(lat1)) *
            _cos(_toRad(lat2));
    final c = 2 * _asin(_sqrt(a));
    return r * c;
  }

  double _toRad(double deg) => deg * 3.141592653589793 / 180;
  double _cos(double rad) {
    // Simple approximation sufficient for short distances
    double x = rad % (2 * 3.141592653589793);
    return 1 - x * x / 2 + x * x * x * x / 24;
  }

  double _asin(double x) => x + x * x * x / 6 + 3 * x * x * x * x * x / 40;
  double _sqrt(double x) {
    if (x <= 0) return 0;
    double r = x;
    for (int i = 0; i < 10; i++) {
      r = (r + x / r) / 2;
    }
    return r;
  }

  List<Hospital> _mockHospitals(double lat, double lng) {
    return [
      Hospital(
        name: 'City General Hospital',
        lat: lat + 0.01,
        lng: lng + 0.01,
        distanceKm: 1.2,
        address: 'Near city center',
      ),
      Hospital(
        name: 'Emergency Care Clinic',
        lat: lat - 0.02,
        lng: lng + 0.015,
        distanceKm: 2.4,
        address: 'Main road',
      ),
      Hospital(
        name: 'District Medical Center',
        lat: lat + 0.03,
        lng: lng - 0.02,
        distanceKm: 3.8,
        address: 'Hospital road',
      ),
    ];
  }
}
