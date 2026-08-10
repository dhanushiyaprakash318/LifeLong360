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
import '../../screens/cpr_assistant_screen.dart';
import '../../screens/sensor_test_screen.dart';
import '../../screens/symptom_triage_screen.dart';
import '../../screens/medication_tracker_screen.dart';
import '../../screens/medical_id_qr_screen.dart';
import '../../theme/tailwind_theme.dart';
import '../../widgets/react_bits/spotlight_card.dart';
import '../../widgets/react_bits/senior_sos_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  int _selectedTab = 0;
  bool _seniorMode = false;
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
      backgroundColor: Tailwind.slate950,
      body: _selectedTab == 0
          ? _buildDashboard()
          : _selectedTab == 1
              ? _buildCaregiverTab()
              : const IncidentHistoryScreen(),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Theme(
      data: ThemeData(brightness: Brightness.dark),
      child: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (i) => setState(() => _selectedTab = i),
        backgroundColor: Tailwind.slate900,
        indicatorColor: Tailwind.emerald500.withOpacity(0.18),
        surfaceTintColor: Colors.transparent,
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, color: Tailwind.slate400),
            selectedIcon: Icon(Icons.home_rounded, color: Tailwind.emerald400),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline, color: Tailwind.slate400),
            selectedIcon: Icon(Icons.people_rounded, color: Tailwind.emerald400),
            label: 'Caregiver',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined, color: Tailwind.slate400),
            selectedIcon: Icon(Icons.history_rounded, color: Tailwind.emerald400),
            label: 'History',
          ),
        ],
      ),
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
                // ─── CPR & Emergency Assistant Banner ───
                _buildCprAssistantCard(context),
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

  // ─── Top Bar ───────────────────────────────────────────────────────────────────
  Widget _buildTopBar(AuthProvider authProvider) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good Morning' : hour < 17 ? 'Good Afternoon' : 'Good Evening';
    final firstName = authProvider.userProfile?.name.split(' ').first ?? 'User';
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: _seniorMode ? 20 : 16, vertical: _seniorMode ? 16 : 12),
      decoration: BoxDecoration(
        color: Tailwind.slate800,
        borderRadius: BorderRadius.circular(_seniorMode ? 24 : 20),
        border: Border.all(
          color: _seniorMode ? Tailwind.emerald400 : Tailwind.slate700,
          width: _seniorMode ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: Tailwind.body(
                      seniorMode: _seniorMode, color: Tailwind.slate400),
                ),
                const SizedBox(height: 2),
                Text(
                  firstName,
                  style: Tailwind.heading2(seniorMode: _seniorMode),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Elder Mode toggle pill
          GestureDetector(
            onTap: () => setState(() => _seniorMode = !_seniorMode),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _seniorMode
                    ? Tailwind.emerald500.withOpacity(0.2)
                    : Tailwind.slate700,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _seniorMode
                      ? Tailwind.emerald400
                      : Tailwind.slate600,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _seniorMode ? '👵' : '👤',
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _seniorMode ? 'Elder ON' : 'Elder Mode',
                    style: TextStyle(
                      color: _seniorMode
                          ? Tailwind.emerald400
                          : Tailwind.slate400,
                      fontSize: _seniorMode ? 13 : 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(Icons.person_outline_rounded,
                color: Tailwind.slate400,
                size: _seniorMode ? 28 : 24),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(
                    builder: (_) => const MedicalProfileScreen())),
          ),
          IconButton(
            icon: Icon(Icons.logout_rounded,
                color: Tailwind.slate400,
                size: _seniorMode ? 28 : 24),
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
    return SpotlightCard(
      spotlightColor: Tailwind.cyan500,
      seniorMode: _seniorMode,
      child: Row(
        children: [
          Container(
            width: _seniorMode ? 70 : 58,
            height: _seniorMode ? 70 : 58,
            decoration: BoxDecoration(
              color: Tailwind.cyan500.withOpacity(0.2),
              shape: BoxShape.circle,
              border: Border.all(
                  color: Tailwind.cyan400.withOpacity(0.5),
                  width: _seniorMode ? 3 : 2),
            ),
            child: _buildAvatar(profile?.photoUrl ?? ''),
          ),
          SizedBox(width: _seniorMode ? 16 : 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile?.name ?? 'User',
                  style: Tailwind.heading2(seniorMode: _seniorMode),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if ((profile?.age ?? 0) > 0) 'Age: ${profile!.age}',
                    if ((profile?.bloodGroup ?? '').isNotEmpty)
                      '🩸 ${profile!.bloodGroup}',
                  ].join('  ·  '),
                  style: Tailwind.body(
                      seniorMode: _seniorMode,
                      color: Tailwind.slate400),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(
                horizontal: _seniorMode ? 14 : 10,
                vertical: _seniorMode ? 8 : 6),
            decoration: BoxDecoration(
              color: Tailwind.emerald500.withOpacity(0.18),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Tailwind.emerald400.withOpacity(0.5)),
            ),
            child: Text(
              '✅ Safe',
              style: Tailwind.badge(
                  seniorMode: _seniorMode, color: Tailwind.emerald400),
            ),
          ),
        ],
      ),
    );
  }

  // ─── SOS Button ─────────────────────────────────────────────────────────────
  Widget _buildSosButton(SosProvider sosProvider, profile) {
    return Center(
      child: SeniorSosButton(
        seniorMode: _seniorMode,
        onTriggered: () {
          sosProvider.startCountdown(triggerType: 'sos_button');
          _showCountdown();
        },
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
            color: sosProvider.isListening ? Tailwind.emerald500 : Tailwind.slate600,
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
                ? Tailwind.emerald500
                : Tailwind.amber500,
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
              color: sensor.isMonitoring ? Tailwind.emerald500 : Tailwind.slate600,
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
            vertical: _seniorMode ? 18 : 14, horizontal: 10),
        decoration: BoxDecoration(
          color: Tailwind.slate800,
          borderRadius: BorderRadius.circular(_seniorMode ? 20 : 16),
          border: Border.all(
            color: color.withOpacity(0.4),
            width: _seniorMode ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.12),
              blurRadius: 10,
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: _seniorMode ? 28 : 22),
            SizedBox(height: _seniorMode ? 8 : 6),
            Text(
              value,
              style: TextStyle(
                fontSize: _seniorMode ? 15 : 13,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                  fontSize: _seniorMode ? 12 : 11,
                  color: Tailwind.slate400),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Quick Actions Grid ───────────────────────────────────────────────────────────
  Widget _buildQuickActionsGrid(BuildContext context) {
    final actions = [
      {'icon': Icons.favorite_rounded, 'label': 'Health', 'sub': 'Medical profile', 'color': Tailwind.cyan500, 'route': const MedicalProfileScreen()},
      {'icon': Icons.chat_bubble_rounded, 'label': 'First Aid AI', 'sub': 'Ask anything', 'color': Tailwind.rose500, 'route': const AiChatScreen()},
      {'icon': Icons.medication_rounded, 'label': 'Medication', 'sub': 'Schedule', 'color': Tailwind.emerald500, 'route': const MedicationScreen()},
      {'icon': Icons.contacts_rounded, 'label': 'Contacts', 'sub': 'Emergency list', 'color': Tailwind.violet500, 'route': const ContactsScreen()},
      {'icon': Icons.health_and_safety_rounded, 'label': 'Symptom Check', 'sub': 'AI triage', 'color': Tailwind.cyan400, 'route': const SymptomTriageScreen()},
      {'icon': Icons.medication_liquid_rounded, 'label': 'Med Tracker', 'sub': 'Dose log', 'color': Tailwind.violet600, 'route': const MedicationTrackerScreen()},
      {'icon': Icons.qr_code_rounded, 'label': 'Medical ID', 'sub': 'QR card', 'color': Tailwind.emerald400, 'route': const MedicalIdQrScreen()},
      {'icon': Icons.local_hospital_rounded, 'label': 'Hospitals', 'sub': 'Find nearby', 'color': Tailwind.rose600, 'route': const NearbyHospitalsScreen()},
    ];

    final cols = _seniorMode ? 2 : 4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.grid_view_rounded, color: Tailwind.slate400, size: _seniorMode ? 20 : 16),
            const SizedBox(width: 8),
            Text(
              'Quick Access',
              style: Tailwind.body(seniorMode: _seniorMode, color: Tailwind.slate400),
            ),
          ],
        ),
        SizedBox(height: _seniorMode ? 14 : 10),
        GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: _seniorMode ? 12 : 10,
          mainAxisSpacing: _seniorMode ? 12 : 10,
          childAspectRatio: _seniorMode ? 1.1 : 0.85,
          children: actions.map((a) {
            final color = a['color'] as Color;
            final icon = a['icon'] as IconData;
            final label = a['label'] as String;
            final sub = a['sub'] as String;
            final route = a['route'] as Widget;
            return SpotlightCard(
              spotlightColor: color,
              seniorMode: _seniorMode,
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => route)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: _seniorMode ? 56 : 42,
                    height: _seniorMode ? 56 : 42,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.18),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: color.withOpacity(0.4),
                          width: _seniorMode ? 2 : 1),
                    ),
                    child: Icon(icon,
                        size: _seniorMode ? 28 : 20, color: color),
                  ),
                  SizedBox(height: _seniorMode ? 10 : 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: _seniorMode ? 15 : 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (!_seniorMode) ...[  
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF94A3B8),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
    // ─── Health Info Card ─────────────────────────────────────────────────────────────
  Widget _buildHealthCard(profile) {
    final conditions = profile?.medicalConditions ?? '';
    final allergies = profile?.allergies ?? '';
    final medications = profile?.medications ?? '';
    final bloodGroup = profile?.bloodGroup ?? '';

    return SpotlightCard(
      spotlightColor: Tailwind.emerald500,
      seniorMode: _seniorMode,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.medical_information_rounded,
                  color: Tailwind.emerald400, size: _seniorMode ? 24 : 20),
              const SizedBox(width: 8),
              Text(
                'Health Information',
                style: Tailwind.heading2(seniorMode: _seniorMode),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const MedicalProfileScreen())),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Tailwind.emerald500.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Tailwind.emerald400.withOpacity(0.4)),
                  ),
                  child: Text(
                    'Edit',
                    style: TextStyle(
                      fontSize: _seniorMode ? 14 : 13,
                      color: Tailwind.emerald400,
                      fontWeight: FontWeight.w700,
                    ),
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

  // ─── CPR Assistant & Sensor Card ──────────────────────────────────────────────
  Widget _buildCprAssistantCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withOpacity(0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.record_voice_over_rounded,
                  color: Colors.white, size: 22),
              SizedBox(width: 8),
              Text(
                'Emergency Assistant',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Spoken CPR guide · Fall sensor diagnostics',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const CprAssistantScreen()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.3), width: 1),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.favorite_rounded,
                            color: Colors.white, size: 24),
                        SizedBox(height: 4),
                        Text(
                          'CPR Guide',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SensorTestScreen()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.3), width: 1),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.sensors_rounded,
                            color: Colors.white, size: 24),
                        SizedBox(height: 4),
                        Text(
                          'Sensor Test',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SymptomTriageScreen()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.3), width: 1),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.health_and_safety_rounded,
                            color: Colors.white, size: 24),
                        SizedBox(height: 4),
                        Text(
                          'Symptom Check',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const MedicalIdQrScreen()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.3), width: 1),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.qr_code_rounded,
                            color: Colors.white, size: 24),
                        SizedBox(height: 4),
                        Text(
                          'Medical ID QR',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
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
