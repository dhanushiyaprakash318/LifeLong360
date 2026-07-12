import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';
import '../../providers/location_provider.dart';
import '../../services/hospital_service.dart';
import '../../services/maps_service.dart';

class NearbyHospitalsScreen extends StatefulWidget {
  const NearbyHospitalsScreen({super.key});

  @override
  State<NearbyHospitalsScreen> createState() => _NearbyHospitalsScreenState();
}

class _NearbyHospitalsScreenState extends State<NearbyHospitalsScreen> {
  final HospitalService _hospitalService = HospitalService();
  final MapsService _mapsService = MapsService();
  final MapController _mapController = MapController();

  List<Hospital> _hospitals = [];
  bool _isLoading = true;
  String? _error;
  Hospital? _selectedHospital;

  @override
  void initState() {
    super.initState();
    _fetchHospitals();
  }

  Future<void> _fetchHospitals() async {
    final locationProvider = Provider.of<LocationProvider>(context, listen: false);
    
    // Ensure location is loaded
    if (locationProvider.currentPosition == null) {
      try {
        await locationProvider.fetchLocation();
      } catch (e) {
        setState(() {
          _error = 'Could not determine location: $e';
          _isLoading = false;
        });
        return;
      }
    }

    final pos = locationProvider.currentPosition;
    if (pos == null) {
      setState(() {
        _error = 'Location is unavailable.';
        _isLoading = false;
      });
      return;
    }

    try {
      final list = await _hospitalService.findNearbyHospitals(
        lat: pos.latitude,
        lng: pos.longitude,
      );
      setState(() {
        _hospitals = list;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error loading hospitals: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final locationProvider = Provider.of<LocationProvider>(context);
    final pos = locationProvider.currentPosition;
    final LatLng userLoc = pos != null ? LatLng(pos.latitude, pos.longitude) : const LatLng(0, 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby Hospitals'),
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Searching for nearby emergency facilities...'),
                ],
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, color: AppTheme.alertColor, size: 48),
                        const SizedBox(height: 16),
                        Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                              _error = null;
                            });
                            _fetchHospitals();
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : Stack(
                  children: [
                    // Map View
                    Column(
                      children: [
                        Expanded(
                          flex: 5,
                          child: FlutterMap(
                            mapController: _mapController,
                            options: MapOptions(
                              initialCenter: userLoc,
                              initialZoom: 14.0,
                              onTap: (_, __) {
                                setState(() {
                                  _selectedHospital = null;
                                });
                              },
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
                                    point: userLoc,
                                    width: 48,
                                    height: 48,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor.withOpacity(0.2),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                      ),
                                      child: const Icon(
                                        Icons.my_location,
                                        color: AppTheme.primaryColor,
                                        size: 24,
                                      ),
                                    ),
                                  ),
                                  // Hospital Markers
                                  ..._hospitals.map((h) {
                                    final isSelected = _selectedHospital?.name == h.name;
                                    return Marker(
                                      point: LatLng(h.lat, h.lng),
                                      width: isSelected ? 56 : 42,
                                      height: isSelected ? 56 : 42,
                                      child: GestureDetector(
                                        onTap: () {
                                          setState(() {
                                            _selectedHospital = h;
                                          });
                                          _mapController.move(LatLng(h.lat, h.lng), 15.0);
                                        },
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 200),
                                          decoration: BoxDecoration(
                                            color: isSelected ? AppTheme.alertColor : Colors.white,
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.2),
                                                blurRadius: 6,
                                                offset: const Offset(0, 3),
                                              ),
                                            ],
                                            border: Border.all(
                                              color: isSelected ? Colors.white : AppTheme.alertColor,
                                              width: 2,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.local_hospital_rounded,
                                            color: isSelected ? Colors.white : AppTheme.alertColor,
                                            size: isSelected ? 28 : 22,
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Bottom list container placeholder spacing
                        const Expanded(
                          flex: 4,
                          child: SizedBox.shrink(),
                        ),
                      ],
                    ),

                    // Selected Hospital Card Overlay or List View sheet
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _selectedHospital != null
                          ? _buildSelectedHospitalCard(_selectedHospital!)
                          : _buildHospitalListView(),
                    ),
                  ],
                ),
    );
  }

  Widget _buildSelectedHospitalCard(Hospital h) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 20,
            offset: const Offset(0, -4),
          )
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.alertColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.local_hospital, color: AppTheme.alertColor, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      h.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      h.address.isNotEmpty ? h.address : 'Address not specified',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '🚗 ${h.distanceKm.toStringAsFixed(1)} km away',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _selectedHospital = null),
              )
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  icon: const Icon(Icons.navigation_outlined, size: 20),
                  label: const Text('Directions', style: TextStyle(fontSize: 16)),
                  onPressed: () => _mapsService.openMapAt(h.lat, h.lng),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.primaryColor, width: 2),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  icon: const Icon(Icons.phone, color: AppTheme.primaryColor, size: 20),
                  label: const Text('Call', style: TextStyle(fontSize: 16, color: AppTheme.primaryColor)),
                  onPressed: () {
                    // Fallback to calling emergency responder composition or local number
                    launchUrl(Uri.parse('tel:112'));
                  },
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildHospitalListView() {
    return Container(
      height: MediaQuery.of(context).size.height * 0.42,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, -6),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Hospitals Nearby (${_hospitals.length})',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textColor),
                ),
                Text(
                  'Sorted by Distance',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                )
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _hospitals.length,
              itemBuilder: (context, index) {
                final h = _hospitals[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                  color: Colors.grey.shade50,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.alertColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.local_hospital, color: AppTheme.alertColor, size: 22),
                    ),
                    title: Text(
                      h.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textColor),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 2),
                        Text(
                          h.address.isNotEmpty ? h.address : 'Address not specified',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '🚗 ${h.distanceKm.toStringAsFixed(1)} km',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                        ),
                      ],
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                    onTap: () {
                      setState(() {
                        _selectedHospital = h;
                      });
                      _mapController.move(LatLng(h.lat, h.lng), 15.0);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
