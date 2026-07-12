import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../services/maps_service.dart';
import '../../models/user_profile.dart';
import '../incidents/incident_history_screen.dart';

class CaregiverScreen extends StatefulWidget {
  const CaregiverScreen({super.key});

  @override
  State<CaregiverScreen> createState() => _CaregiverScreenState();
}

class _CaregiverScreenState extends State<CaregiverScreen> with SingleTickerProviderStateMixin {
  final FirestoreService _firestoreService = FirestoreService();
  final MapsService _mapsService = MapsService();
  final MapController _mapController = MapController();
  final _emailController = TextEditingController();

  UserProfile? _selectedPatient;
  bool _isLinking = false;
  late AnimationController _blinkController;
  late Animation<double> _blinkAnimation;

  @override
  void initState() {
    super.initState();
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    _blinkAnimation = Tween<double>(begin: 0.2, end: 1.0).animate(
      CurvedAnimation(parent: _blinkController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _blinkController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _showAddPatientDialog(String caregiverUid) {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: const Text('Add Person to Monitor', style: TextStyle(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Enter the email address of the person you want to monitor in real-time.'),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email Address',
                      hintText: 'user@example.com',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _isLinking
                      ? null
                      : () async {
                          final email = _emailController.text.trim();
                          if (email.isEmpty) return;

                          setDialogState(() => _isLinking = true);

                          final success = await _firestoreService.addPatientByEmail(caregiverUid, email);

                          setDialogState(() => _isLinking = false);
                          if (context.mounted) {
                            Navigator.pop(context);
                            _emailController.clear();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(success
                                    ? 'Successfully linked!'
                                    : 'User not found. Please verify the email.'),
                                backgroundColor: success ? const Color(0xFF16A34A) : AppTheme.alertColor,
                              ),
                            );
                          }
                        },
                  child: _isLinking
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildAvatar(String photoUrl, double size) {
    if (photoUrl.startsWith('data:image')) {
      try {
        final base64String = photoUrl.split(',').last;
        final Uint8List bytes = base64Decode(base64String);
        return ClipOval(
          child: Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Icon(Icons.person, size: size * 0.6, color: Colors.grey),
          ),
        );
      } catch (_) {}
    }
    return Icon(Icons.person_outline_rounded, size: size * 0.6, color: AppTheme.textColor);
  }

  Color _getBatteryColor(int level) {
    if (level > 50) return const Color(0xFF16A34A); // Green
    if (level > 20) return Colors.orange;
    return AppTheme.alertColor; // Red
  }

  IconData _getBatteryIcon(int level) {
    if (level > 80) return Icons.battery_full_rounded;
    if (level > 50) return Icons.battery_6_bar_rounded;
    if (level > 20) return Icons.battery_3_bar_rounded;
    return Icons.battery_alert_rounded;
  }

  String _formatLastActive(DateTime? lastActive) {
    if (lastActive == null) return 'Never';
    final diff = DateTime.now().difference(lastActive);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final uid = authProvider.currentUser?.uid;

    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in to use caregiver monitoring.')),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Caregiver Hub'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_rounded),
            tooltip: 'Add Monitored Person',
            onPressed: () => _showAddPatientDialog(uid),
          ),
        ],
      ),
      body: StreamBuilder<List<UserProfile>>(
        stream: _firestoreService.getMonitoredPatientsStream(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error loading monitored persons: ${snapshot.error}'));
          }

          final patients = snapshot.data ?? [];
          if (patients.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
                      ),
                      child: Icon(Icons.people_outline_rounded, size: 64, color: AppTheme.primaryColor.withOpacity(0.6)),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'No Monitored Persons',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textColor),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Link a family member or patient using their email to monitor their battery, location, and safety status.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.4),
                    ),
                    const SizedBox(height: 28),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Person'),
                      onPressed: () => _showAddPatientDialog(uid),
                    ),
                  ],
                ),
              ),
            );
          }

          return Stack(
            children: [
              // Patient List
              ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                itemCount: patients.length,
                itemBuilder: (context, index) {
                  final p = patients[index];
                  final isEmergency = p.isEmergency;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: isEmergency ? const Color(0xFFFEF2F2) : Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: isEmergency ? AppTheme.alertColor : Colors.white,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () {
                        setState(() {
                          _selectedPatient = p;
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            // Avatar
                            Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryColor.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: _buildAvatar(p.photoUrl, 60),
                                ),
                                Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    color: isEmergency ? AppTheme.alertColor : const Color(0xFF16A34A),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 16),
                            // Details
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.name,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(_getBatteryIcon(p.batteryLevel),
                                          size: 16, color: _getBatteryColor(p.batteryLevel)),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${p.batteryLevel}%',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: _getBatteryColor(p.batteryLevel),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'Active: ${_formatLastActive(p.lastActive)}',
                                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Action
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (isEmergency)
                                  FadeTransition(
                                    opacity: _blinkAnimation,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppTheme.alertColor,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        '🆘 HELP',
                                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      'Safe',
                                      style: TextStyle(color: Color(0xFF15803D), fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                const SizedBox(height: 8),
                                const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Detailed slide-up view if patient selected
              if (_selectedPatient != null) _buildPatientDetailsOverlay(uid),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPatientDetailsOverlay(String caregiverUid) {
    final p = _selectedPatient!;
    final userLoc = LatLng(p.latitude, p.longitude);
    final hasCoords = p.latitude != 0.0 && p.longitude != 0.0;

    return Container(
      color: Colors.black.withOpacity(0.4),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() => _selectedPatient = null),
            child: Container(
              height: MediaQuery.of(context).size.height * 0.15,
              color: Colors.transparent,
            ),
          ),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Title Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                    child: Row(
                      children: [
                        _buildAvatar(p.photoUrl, 48),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              Text('Patient · ${p.phone}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(() => _selectedPatient = null),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),

                  // Mini Map
                  Expanded(
                    child: hasCoords
                        ? FlutterMap(
                            mapController: _mapController,
                            options: MapOptions(
                              initialCenter: userLoc,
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
                                    point: userLoc,
                                    width: 80,
                                    height: 80,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        // Blinking beacon if emergency
                                        if (p.isEmergency)
                                          FadeTransition(
                                            opacity: _blinkAnimation,
                                            child: Container(
                                              width: 60,
                                              height: 60,
                                              decoration: BoxDecoration(
                                                color: AppTheme.alertColor.withOpacity(0.3),
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ),
                                        Container(
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: p.isEmergency ? AppTheme.alertColor : AppTheme.primaryColor,
                                              width: 3,
                                            ),
                                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 8)],
                                          ),
                                          child: _buildAvatar(p.photoUrl, 44),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          )
                        : Container(
                            color: Colors.grey.shade100,
                            child: const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.location_off_rounded, size: 48, color: Colors.grey),
                                  SizedBox(height: 12),
                                  Text('Location not available yet for this user.'),
                                ],
                              ),
                            ),
                          ),
                  ),

                  // Action Buttons Footer
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, -3))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryColor,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                                icon: const Icon(Icons.phone),
                                label: const Text('Call Patient'),
                                onPressed: () => launchUrl(Uri.parse('tel:${p.phone}')),
                              ),
                            ),
                            if (hasCoords) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: AppTheme.primaryColor, width: 2),
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  icon: const Icon(Icons.directions_rounded, color: AppTheme.primaryColor),
                                  label: const Text('Directions', style: TextStyle(color: AppTheme.primaryColor)),
                                  onPressed: () => _mapsService.openMapAt(p.latitude, p.longitude),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: Colors.grey.shade300),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                ),
                                icon: const Icon(Icons.history_rounded, color: AppTheme.textColor),
                                label: const Text('Emergency Logs', style: TextStyle(color: AppTheme.textColor)),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => Scaffold(
                                        appBar: AppBar(title: Text('${p.name}\'s History')),
                                        body: IncidentHistoryScreen(patientUid: p.uid),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: AppTheme.alertColor),
                              tooltip: 'Stop Monitoring',
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('Confirm Remove'),
                                    content: Text('Are you sure you want to stop monitoring ${p.name}?'),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.alertColor),
                                        onPressed: () => Navigator.pop(context, true),
                                        child: const Text('Remove'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  await _firestoreService.removePatient(caregiverUid, p.uid);
                                  setState(() {
                                    _selectedPatient = null;
                                  });
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
