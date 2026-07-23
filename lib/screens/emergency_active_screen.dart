import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/incident.dart';
import '../models/user_profile.dart';
import '../services/alert_service.dart';
import '../services/location_service.dart';
import '../services/storage_service.dart';
import '../services/hospital_service.dart';
import '../services/maps_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';

enum _StepState { pending, running, done, failed }

class EmergencyActiveScreen extends StatefulWidget {
  final UserProfile profile;
  final String emergencyType;
  const EmergencyActiveScreen({super.key, required this.profile, required this.emergencyType});
  @override
  State<EmergencyActiveScreen> createState() => _EmergencyActiveScreenState();
}

class _EmergencyActiveScreenState extends State<EmergencyActiveScreen> {
  final _locationService = LocationService();
  final _alertService = AlertService();
  final _storage = StorageService();
  final _hospitalService = HospitalService();
  final _mapsService = MapsService();

  Position? _position;
  String _aiSummary = '';
  bool _contactsAlerted = false;
  final MapController _mapController = MapController();
  List<Hospital> _hospitals = [];
  bool _isLoadingHospitals = false;

  final Map<String, _StepState> _steps = {
    'location': _StepState.pending,
    'summary': _StepState.pending,
    'alerts': _StepState.pending,
  };

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() => _steps['location'] = _StepState.running);
    final pos = await _locationService.getCurrentPosition();
    setState(() {
      _position = pos;
      _steps['location'] = pos != null ? _StepState.done : _StepState.failed;
    });
    
    if (pos != null) {
      _mapController.move(LatLng(pos.latitude, pos.longitude), 15);
      _fetchHospitals(pos.latitude, pos.longitude);
    }

    setState(() => _steps['summary'] = _StepState.running);
    final summary = _alertService.buildAiSummary(profile: widget.profile, emergencyType: _labelFor(widget.emergencyType));
    setState(() {
      _aiSummary = summary;
      _steps['summary'] = _StepState.done;
    });

    setState(() => _steps['alerts'] = _StepState.running);
    if (widget.profile.contacts.isNotEmpty) {
      final message = _alertService.buildAlertMessage(
        profile: widget.profile, emergencyType: _labelFor(widget.emergencyType),
        lat: pos?.latitude, lng: pos?.longitude, time: DateTime.now(),
      );
      await _alertService.alertAllContacts(contacts: widget.profile.contacts, message: message);
      setState(() {
        _contactsAlerted = true;
        _steps['alerts'] = _StepState.done;
      });
    } else {
      setState(() => _steps['alerts'] = _StepState.failed);
    }

    await _storage.addIncident(Incident(
      timestamp: DateTime.now(),
      type: widget.emergencyType,
      latitude: pos?.latitude,
      longitude: pos?.longitude,
      contactsNotified: _contactsAlerted ? widget.profile.contacts.map((c) => c.name).toList() : [],
      aiSummary: summary,
      resolutionStatus: 'ongoing',
    ));
  }

  Future<void> _fetchHospitals(double lat, double lng) async {
    setState(() => _isLoadingHospitals = true);
    try {
      final list = await _hospitalService.findNearbyHospitals(lat: lat, lng: lng);
      setState(() {
        _hospitals = list;
      });
    } catch (e) {
      debugPrint('Error fetching hospitals: $e');
    } finally {
      setState(() => _isLoadingHospitals = false);
    }
  }

  void _markResolved() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.bgDeep,
        appBar: AppBar(title: const Text('Emergency active'), automaticallyImplyLeading: false),
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.bgGradient),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
            children: [
              GlassCard(
                tint: AppColors.dangerDim,
                child: Row(children: [
                  const Icon(Icons.sos_rounded, color: AppColors.danger, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_labelFor(widget.emergencyType), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const Text('Contacts and responders are being informed', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 20),
              _stepRow('location', Icons.my_location_rounded, 'Capturing GPS location'),
              _stepRow('summary', Icons.summarize_outlined, 'Generating emergency summary'),
              _stepRow('alerts', Icons.campaign_rounded, 'Alerting emergency contacts'),
              const SizedBox(height: 20),
              
              // Embedded map using OpenStreetMap
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.md),
                child: SizedBox(
                  height: 250,
                  child: _position != null
                      ? FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: LatLng(_position!.latitude, _position!.longitude),
                            initialZoom: 14.0,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.example.lifeline360',
                            ),
                            MarkerLayer(
                              markers: [
                                // User Marker
                                Marker(
                                  point: LatLng(_position!.latitude, _position!.longitude),
                                  width: 60,
                                  height: 60,
                                  child: const Icon(
                                    Icons.my_location,
                                    color: AppColors.safe,
                                    size: 36,
                                  ),
                                ),
                                // Hospital Markers
                                ..._hospitals.map((h) => Marker(
                                      point: LatLng(h.lat, h.lng),
                                      width: 45,
                                      height: 45,
                                      child: GestureDetector(
                                        onTap: () {
                                          _mapsService.openMapAt(h.lat, h.lng);
                                        },
                                        child: const CircleAvatar(
                                          backgroundColor: AppColors.danger,
                                          radius: 16,
                                          child: Icon(Icons.local_hospital, color: Colors.white, size: 18),
                                        ),
                                      ),
                                    )),
                              ],
                            ),
                          ],
                        )
                      : Container(
                          color: AppColors.bgCard,
                          child: const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
                                SizedBox(height: 12),
                                Text('Locating you…', style: TextStyle(color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 20),
              
              // Nearby Hospitals Section
              if (_position != null) ...[
                const Text('Nearby medical centers', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                if (_isLoadingHospitals)
                  const Center(child: Padding(padding: EdgeInsets.all(16.0), child: CircularProgressIndicator()))
                else if (_hospitals.isEmpty)
                  const GlassCard(child: Text('No hospitals found nearby.', style: TextStyle(color: AppColors.textSecondary)))
                else
                  ..._hospitals.take(4).map((h) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GlassCard(
                          child: Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: AppColors.dangerGlow,
                                child: Icon(Icons.local_hospital, color: AppColors.danger),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(h.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${h.distanceKm.toStringAsFixed(1)} km away' + (h.address.isNotEmpty ? ' · ${h.address}' : ''),
                                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.navigation_rounded, color: AppColors.safe),
                                onPressed: () => _mapsService.openMapAt(h.lat, h.lng),
                              ),
                            ],
                          ),
                        ),
                      )),
                const SizedBox(height: 20),
              ],

              if (_aiSummary.isNotEmpty) ...[
                const Text('Summary sent to contacts', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                GlassCard(child: Text(_aiSummary, style: const TextStyle(height: 1.5))),
                const SizedBox(height: 20),
              ],
              GlassCard(
                child: const Row(children: [
                  Icon(Icons.share_location_rounded, color: AppColors.safe),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Caregivers with access can see your live location on their device.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ),
                ]),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _markResolved,
                  child: const Padding(padding: EdgeInsets.symmetric(vertical: 4), child: Text('Mark as resolved')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepRow(String key, IconData icon, String label) {
    final state = _steps[key] ?? _StepState.pending;
    Widget trailing;
    switch (state) {
      case _StepState.running:
        trailing = const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2));
        break;
      case _StepState.done:
        trailing = const Icon(Icons.check_circle, color: AppColors.safe, size: 20);
        break;
      case _StepState.failed:
        trailing = const Icon(Icons.error_outline, color: AppColors.amberInfo, size: 20);
        break;
      case _StepState.pending:
        trailing = const Icon(Icons.circle_outlined, color: AppColors.textMuted, size: 20);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Icon(icon, color: AppColors.textSecondary, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
          trailing,
        ]),
      ),
    );
  }

  String _labelFor(String type) {
    switch (type) {
      case 'fall_detected': return 'Possible fall detected';
      case 'voice': return 'Voice-triggered emergency';
      default: return 'Manual SOS';
    }
  }
}
