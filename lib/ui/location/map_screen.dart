import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../providers/location_provider.dart';
import '../../services/maps_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapsService _mapsService = MapsService();
  final MapController _mapController = MapController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    final locationProvider = Provider.of<LocationProvider>(context, listen: false);
    try {
      await locationProvider.fetchLocation();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Location & Hospitals'),
        actions: [
          IconButton(
            icon: const Icon(Icons.local_hospital),
            tooltip: 'Find Nearby Hospitals',
            onPressed: () async {
              try {
                await _mapsService.navigateTo('nearby hospital');
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
          )
        ],
      ),
      body: Consumer<LocationProvider>(
        builder: (context, locationProvider, child) {
          if (_isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final pos = locationProvider.currentPosition;
          if (pos == null) {
            return const Center(child: Text('Could not determine location.'));
          }

          final userLocation = LatLng(pos.latitude, pos.longitude);

          return FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: userLocation,
              initialZoom: 15.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.lifeline360',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: userLocation,
                    width: 80,
                    height: 80,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 40,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          final pos = Provider.of<LocationProvider>(context, listen: false).currentPosition;
          if (pos != null) {
            _mapController.move(LatLng(pos.latitude, pos.longitude), 15.0);
          }
        },
        child: const Icon(Icons.my_location),
      ),
    );
  }
}
