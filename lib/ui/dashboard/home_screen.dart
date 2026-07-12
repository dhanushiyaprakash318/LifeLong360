import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/sos_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/sensor_provider.dart';
import '../../services/firestore_service.dart';
import '../auth/login_screen.dart';
import '../profile/medical_profile_screen.dart';
import '../ai_first_aid/ai_chat_screen.dart';
import '../contacts/contacts_screen.dart';
import '../location/map_screen.dart';
import 'medication_screen.dart';
import 'sos_countdown_screen.dart';
import '../hospitals/nearby_hospitals_screen.dart';
import '../caregiver/caregiver_screen.dart';
import '../incidents/incident_history_screen.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  int _selectedTab = 0;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.97, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initServices();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _initServices() async {
    final locationProvider =
        Provider.of<LocationProvider>(context, listen: false);
    final sosProvider = Provider.of<SosProvider>(context, listen: false);
    final sensorProvider = Provider.of<SensorProvider>(context, listen: false);

    // Start location tracking
    try {
      await locationProvider.fetchLocation();
      locationProvider.startTracking();
    } catch (_) {}

    // Start fall detection
    sensorProvider.startMonitoring(() {
      if (mounted) {
        _onFallDetected();
      }
    });

    // Start voice listening automatically
    // (optional — only if user enables it)
  }

  void _onFallDetected() {
    final sosProvider = Provider.of<SosProvider>(context, listen: false);
    if (sosProvider.state == SosState.idle) {
      sosProvider.triggerFallDetection();
      _showCountdown();
    }
  }

  void _showCountdown() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SosCountdownScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: _selectedTab == 0
          ? _buildDashboard()
          : _selectedTab == 1
              ? _buildCaregiverTab()
              : const IncidentHistoryScreen(),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return NavigationBar(
      selectedIndex: _selectedTab,
      onDestinationSelected: (i) => setState(() => _selectedTab = i),
      backgroundColor: Colors.white,
      indicatorColor: AppTheme.primaryColor.withOpacity(0.12),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded, color: AppTheme.primaryColor),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.people_outline),
          selectedIcon:
              Icon(Icons.people_rounded, color: AppTheme.primaryColor),
          label: 'Caregiver',
        ),
        NavigationDestination(
          icon: Icon(Icons.history_outlined),
          selectedIcon:
              Icon(Icons.history_rounded, color: AppTheme.primaryColor),
          label: 'History',
        ),
      ],
    );
  }

  Widget _buildDashboard() {
    final authProvider = Provider.of<AuthProvider>(context);
    final sosProvider = Provider.of<SosProvider>(context);
    final locationProvider = Provider.of<LocationProvider>(context);
    final profile = authProvider.userProfile;

    return Stack(
      children: [
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTopBar(authProvider),
                const SizedBox(height: 16),
                _buildProfileCard(profile),
                const SizedBox(height: 20),
                // SOS Button — most prominent element
                _buildSosButton(sosProvider, profile),
                const SizedBox(height: 20),
                // Status Cards Row
                _buildStatusRow(sosProvider, locationProvider),
                const SizedBox(height: 20),
                // Quick Actions
                _buildQuickActionsGrid(context),
                const SizedBox(height: 20),
                // Health Info Card
                _buildHealthCard(profile),
                const SizedBox(height: 20),
                // Emergency Contacts
                _buildContactsSection(authProvider),
                const SizedBox(height: 20),
                // Nearby Hospitals Button
                _buildHospitalsButton(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        // SOS Active Overlay
        if (sosProvider.isSosActive)
          _buildSosActiveOverlay(context, sosProvider, authProvider),
      ],
    );
  }

  Widget _buildCaregiverTab() {
    return const CaregiverScreen();
  }

  // ─── Top Bar ──────────────────────────────────────────────────────────────────
  Widget _buildTopBar(AuthProvider authProvider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Good ${_greeting()},',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            Text(
              authProvider.userProfile?.name.split(' ').first ?? 'User',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.textColor,
              ),
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.person_outline_rounded),
              color: AppTheme.textColor,
              tooltip: 'Medical Profile',
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const MedicalProfileScreen())),
            ),
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              color: AppTheme.textColor,
              tooltip: 'Logout',
              onPressed: () async {
                await authProvider.logout();
                if (mounted) {
                  Navigator.pushReplacement(context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()));
                }
              },
            ),
          ],
        ),
      ],
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }

  Widget _buildAvatar(String photoUrl) {
    if (photoUrl.startsWith('data:image')) {
      try {
        final base64String = photoUrl.split(',').last;
        final Uint8List bytes = base64Decode(base64String);
        return ClipOval(
          child: Image.memory(
            bytes,
            width: 58,
            height: 58,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 32, color: Colors.white),
          ),
        );
      } catch (_) {}
    }
    return const Icon(Icons.person, size: 32, color: Colors.white);
  }

  // ─── Profile Card ──────────────────────────────────────────────────────────
  Widget _buildProfileCard(profile) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1583A8), Color(0xFF0A4B6B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.4), width: 2),
            ),
            child: _buildAvatar(profile?.photoUrl ?? ''),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile?.name ?? 'User',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    if ((profile?.age ?? 0) > 0) 'Age: ${profile!.age}',
                    if ((profile?.bloodGroup ?? '').isNotEmpty)
                      '🩸 ${profile!.bloodGroup}',
                  ].join('  ·  '),
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '✅ Safe',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── SOS Button ───────────────────────────────────────────────────────────────
  Widget _buildSosButton(SosProvider sosProvider, profile) {
    return ScaleTransition(
      scale: _pulseAnimation,
      child: GestureDetector(
        onTap: () {
          sosProvider.startCountdown(triggerType: 'sos_button');
          _showCountdown();
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFDC2626), Color(0xFF991B1B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFDC2626).withOpacity(0.4),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Column(
            children: [
              Icon(Icons.sos_rounded, color: Colors.white, size: 52),
              SizedBox(height: 8),
              Text(
                'SOS — PRESS FOR HELP',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Alerts family & emergency services',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Status Row ───────────────────────────────────────────────────────────────
  Widget _buildStatusRow(SosProvider sosProvider, LocationProvider locationProvider) {
    return Row(
      children: [
        Expanded(
          child: _statusCard(
            icon: Icons.mic_rounded,
            label: 'Voice',
            value: sosProvider.isListening ? 'Active' : 'Off',
            color: sosProvider.isListening
                ? const Color(0xFF16A34A)
                : Colors.grey,
            onTap: () => sosProvider.toggleVoiceListening(),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statusCard(
            icon: Icons.location_on_rounded,
            label: 'Location',
            value: locationProvider.currentPosition != null ? 'Live' : 'Fetch',
            color: locationProvider.currentPosition != null
                ? const Color(0xFF16A34A)
                : Colors.orange,
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const MapScreen())),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Consumer<SensorProvider>(
            builder: (ctx, sensor, _) => _statusCard(
              icon: Icons.sensors_rounded,
              label: 'Fall Det.',
              value: sensor.isMonitoring ? 'On' : 'Off',
              color: sensor.isMonitoring
                  ? const Color(0xFF16A34A)
                  : Colors.grey,
              onTap: () {
                if (sensor.isMonitoring) {
                  sensor.stopMonitoring();
                } else {
                  sensor.startMonitoring(_onFallDetected);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _statusCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Quick Actions Grid ────────────────────────────────────────────────────────
  Widget _buildQuickActionsGrid(BuildContext context) {
    final actions = [
      {
        'icon': Icons.favorite_rounded,
        'label': 'Health',
        'color': const Color(0xFF2563EB),
        'bg': AppTheme.healthCardBg,
        'route': const MedicalProfileScreen(),
      },
      {
        'icon': Icons.chat_bubble_rounded,
        'label': 'First Aid AI',
        'color': const Color(0xFFDC2626),
        'bg': AppTheme.checkupCardBg,
        'route': const AiChatScreen(),
      },
      {
        'icon': Icons.medication_rounded,
        'label': 'Medication',
        'color': const Color(0xFF16A34A),
        'bg': AppTheme.medicationCardBg,
        'route': const MedicationScreen(),
      },
      {
        'icon': Icons.contacts_rounded,
        'label': 'Contacts',
        'color': const Color(0xFF9333EA),
        'bg': const Color(0xFFF3E8FF),
        'route': const ContactsScreen(),
      },
    ];

    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 0.85,
      children: actions.map((a) {
        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => a['route'] as Widget),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            decoration: BoxDecoration(
              color: a['bg'] as Color,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.7),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(a['icon'] as IconData,
                      size: 22, color: a['color'] as Color),
                ),
                const SizedBox(height: 8),
                Text(
                  a['label'] as String,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ─── Health Info Card ─────────────────────────────────────────────────────────
  Widget _buildHealthCard(profile) {
    final conditions = profile?.medicalConditions ?? '';
    final allergies = profile?.allergies ?? '';
    final medications = profile?.medications ?? '';
    final bloodGroup = profile?.bloodGroup ?? '';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.medical_information_rounded,
                  color: AppTheme.primaryColor, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Health Information',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textColor,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const MedicalProfileScreen())),
                child: const Text(
                  'Edit',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          _healthRow('🩸 Blood Group', bloodGroup.isNotEmpty ? bloodGroup : '—'),
          _healthRow('🏥 Conditions',
              conditions.isNotEmpty ? conditions : 'None'),
          _healthRow('💊 Medications',
              medications.isNotEmpty ? medications : 'None'),
          _healthRow(
              '⚠️ Allergies', allergies.isNotEmpty ? allergies : 'None'),
        ],
      ),
    );
  }

  Widget _healthRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textColor),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Emergency Contacts Section ───────────────────────────────────────────────
  Widget _buildContactsSection(AuthProvider authProvider) {
    final uid = authProvider.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Emergency Contacts',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textColor,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ContactsScreen())),
              child: const Text(
                'Manage',
                style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder(
          stream: Provider.of<AuthProvider>(context, listen: false)
              .currentUser != null
              ? _firestoreStream(uid)
              : const Stream.empty(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: SizedBox(
                  height: 40,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }
            final contacts = snapshot.data as List<dynamic>? ?? [];
            if (contacts.isEmpty) {
              return GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const ContactsScreen())),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: Colors.grey.shade200, style: BorderStyle.solid),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_circle_outline,
                          color: AppTheme.primaryColor),
                      SizedBox(width: 8),
                      Text(
                        'Add Emergency Contact',
                        style: TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              );
            }
            return Column(
              children: contacts.map((c) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 6)
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            (c.name.isNotEmpty ? c.name[0] : '?')
                                .toUpperCase(),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.name,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textColor),
                            ),
                            Text(
                              '${c.relation} · ${c.phone}',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () =>
                            launchUrl(Uri.parse('tel:${c.phone}')),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A).withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.phone_rounded,
                              color: Color(0xFF16A34A), size: 18),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Stream _firestoreStream(String uid) {
    return FirestoreService().getContactsStream(uid);
  }

  // ─── Hospitals Button ─────────────────────────────────────────────────────────
  Widget _buildHospitalsButton() {
    return GestureDetector(
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NearbyHospitalsScreen())),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0E7490), Color(0xFF0F766E)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0E7490).withOpacity(0.3),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_hospital_rounded, color: Colors.white, size: 26),
            SizedBox(width: 10),
            Text(
              'Find Nearby Hospitals',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 14),
          ],
        ),
      ),
    );
  }

  // ─── SOS Active Overlay ───────────────────────────────────────────────────────
  Widget _buildSosActiveOverlay(
      BuildContext context, SosProvider sosProvider, AuthProvider authProvider) {
    final profile = authProvider.userProfile;

    // Auto-send alerts once active
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (sosProvider.isSosActive &&
          sosProvider.lat != null &&
          profile != null &&
          authProvider.currentUser != null) {
        sosProvider.sendAlerts(
          uid: authProvider.currentUser!.uid,
          profile: profile,
        );
      }
    });

    return Container(
      color: const Color(0xFFDC2626).withOpacity(0.96),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              // Pulsing icon
              _PulsingIcon(),
              const SizedBox(height: 28),
              const Text(
                'SOS ALERT ACTIVE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              if (sosProvider.address.isNotEmpty)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_on, color: Colors.white70, size: 16),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          sosProvider.address,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                )
              else
                const Text(
                  'Fetching your location…',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              const SizedBox(height: 16),
              if (sosProvider.contactsNotified.isNotEmpty)
                Text(
                  '✅ Alerts sent to ${sosProvider.contactsNotified.length} contact(s)',
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 14),
                ),
              const Spacer(),
              // Quick actions
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const NearbyHospitalsScreen())),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.local_hospital_rounded,
                                color: Colors.white, size: 24),
                            SizedBox(height: 4),
                            Text('Hospitals',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const AiChatScreen())),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.medical_services_rounded,
                                color: Colors.white, size: 24),
                            SizedBox(height: 4),
                            Text('First Aid',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () =>
                          launchUrl(Uri.parse('tel:112')),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.phone_rounded,
                                color: Colors.white, size: 24),
                            SizedBox(height: 4),
                            Text('Call 112',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFFDC2626),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  onPressed: () => sosProvider.cancelSos(),
                  child: const Text(
                    'CANCEL SOS',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}



// Pulsing animation widget for SOS overlay
class _PulsingIcon extends StatefulWidget {
  @override
  State<_PulsingIcon> createState() => _PulsingIconState();
}

class _PulsingIconState extends State<_PulsingIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.9, end: 1.1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _animation,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.warning_amber_rounded,
          size: 72,
          color: Color(0xFFDC2626),
        ),
      ),
    );
  }
}
