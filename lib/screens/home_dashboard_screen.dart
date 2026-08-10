import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../services/fall_detection_service.dart';
import '../services/hospital_service.dart';
import '../services/location_service.dart';
import '../services/maps_service.dart';
import '../services/storage_service.dart';
import '../services/alert_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/pulse_sos_button.dart';
import 'first_aid_screen.dart';
import 'incident_history_screen.dart';
import '../ui/dashboard/medication_screen.dart';
import '../ui/caregiver/caregiver_screen.dart';
import 'profile_setup_screen.dart';
import 'sos_countdown_screen.dart';
import 'sensor_test_screen.dart';
import 'cpr_assistant_screen.dart';
import 'symptom_triage_screen.dart';
import 'medication_tracker_screen.dart';
import 'medical_id_qr_screen.dart';
import '../theme/tailwind_theme.dart';
import '../widgets/react_bits/senior_header.dart';
import '../widgets/react_bits/senior_sos_button.dart';
import '../widgets/react_bits/spotlight_card.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});
  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen>
    with TickerProviderStateMixin {
  final _storage = StorageService();
  final _fallDetector = FallDetectionService();
  final _hospitalService = HospitalService();
  final _locationService = LocationService();
  final _mapsService = MapsService();
  final _alertService = AlertService();
  final _battery = Battery();

  UserProfile? _profile;
  Position? _currentPosition;
  List<Hospital> _hospitals = [];
  bool _loadingHospitals = false;
  bool _locationFetched = false;

  // Accessibility toggle state
  bool _elderMode = false;

  // Battery monitoring status
  int _batteryLevel = 100;
  bool _batteryWarningTriggered = false;
  StreamSubscription<BatteryState>? _batterySubscription;

  // Check-in timer system
  Timer? _checkInTimer;
  int _checkInSecondsLeft = 600; // 10 minutes default check-in
  bool _checkInActive = true;

  // AI Support chat
  final List<_ChatMessage> _chatMessages = [];
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _chatScroll = ScrollController();
  bool _aiThinking = false;

  // Section expand states
  bool _hospitalsExpanded = true;
  bool _aiExpanded = false;
  bool _contactsExpanded = false;

  late AnimationController _greetingAnim;
  late AnimationController _radarController;

  @override
  void initState() {
    super.initState();
    _greetingAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();

    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _load();
    _initBattery();
    _startCheckInTimer();
    DateTime? _lastFallTrigger;
    _fallDetector.start(onPossibleFall: () {
      final now = DateTime.now();
      if (_lastFallTrigger != null && now.difference(_lastFallTrigger!).inSeconds < 30) return;
      _lastFallTrigger = now;
      if (mounted) _startEmergency('fall_detected');
    });
    _fetchLocationAndHospitals();
    
    // Seed AI chat
    _chatMessages.add(_ChatMessage(
      text: '👋 Hi! I\'m your AI health assistant. Ask me anything — first aid tips, what to do in an emergency, or about your medical details.',
      isUser: false,
    ));
  }

  Future<void> _load() async {
    final p = await _storage.loadProfile();
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _profile = p;
      _elderMode = prefs.getBool('elder_mode') ?? false;
    });
  }

  Future<void> _toggleElderMode() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _elderMode = !_elderMode;
      prefs.setBool('elder_mode', _elderMode);
    });
  }

  // Initialize Battery state and listener
  Future<void> _initBattery() async {
    try {
      final lvl = await _battery.batteryLevel;
      setState(() => _batteryLevel = lvl);
      _checkBatteryStatus(lvl);
    } catch (_) {}

    _batterySubscription = _battery.onBatteryStateChanged.listen((BatteryState state) async {
      try {
        final lvl = await _battery.batteryLevel;
        if (mounted) {
          setState(() => _batteryLevel = lvl);
          _checkBatteryStatus(lvl);
        }
      } catch (_) {}
    });
  }

  void _checkBatteryStatus(int level) {
    if (level < 15 && !_batteryWarningTriggered) {
      setState(() => _batteryWarningTriggered = true);
      // Auto warn emergency contacts with current location
      _sendLowBatteryAlert();
    } else if (level >= 15) {
      setState(() => _batteryWarningTriggered = false);
    }
  }

  Future<void> _sendLowBatteryAlert() async {
    if (_profile == null || _profile!.contacts.isEmpty) return;
    final pos = _currentPosition;
    final message = '⚠️ LifeLine 360 critical battery warning: ${_profile!.name}\'s phone is at $_batteryLevel% battery. '
        'Last coordinates: ${pos != null ? "https://maps.google.com/?q=${pos.latitude},${pos.longitude}" : "unavailable"}';
    await _alertService.alertAllContacts(contacts: _profile!.contacts, message: message);
  }

  // Check-in timer system loop
  void _startCheckInTimer() {
    _checkInTimer?.cancel();
    _checkInTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_checkInActive && _checkInSecondsLeft > 0) {
        setState(() => _checkInSecondsLeft--);
        if (_checkInSecondsLeft <= 0) {
          timer.cancel();
          _startEmergency('inactivity_timeout');
        }
      }
    });
  }

  void _resetCheckIn() {
    setState(() {
      _checkInSecondsLeft = 600; // Reset to 10 minutes
      _checkInActive = true;
    });
    _startCheckInTimer();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Safety verification verified! Timer reset to 10:00.',
          style: TextStyle(
            fontSize: _elderMode ? 18 : 14,
            fontWeight: _elderMode ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        backgroundColor: AppColors.safe,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _formatCheckInTime() {
    final minutes = (_checkInSecondsLeft ~/ 60).toString().padLeft(2, '0');
    final seconds = (_checkInSecondsLeft % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _fetchLocationAndHospitals() async {
    setState(() => _loadingHospitals = true);
    try {
      final pos = await _locationService.getCurrentPosition();
      if (pos != null && mounted) {
        setState(() {
          _currentPosition = pos;
          _locationFetched = true;
        });
        final hospitals = await _hospitalService.findNearbyHospitals(
          lat: pos.latitude,
          lng: pos.longitude,
        );
        if (mounted) setState(() => _hospitals = hospitals);
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingHospitals = false);
  }

  void _startEmergency(String type) {
    final profile = _profile ?? UserProfile.empty();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            SosCountdownScreen(profile: profile, emergencyType: type),
      ),
    );
  }

  @override
  void dispose() {
    _fallDetector.stop();
    _greetingAnim.dispose();
    _radarController.dispose();
    _chatController.dispose();
    _chatScroll.dispose();
    _batterySubscription?.cancel();
    _checkInTimer?.cancel();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────
  //  AI Chat Logic
  // ─────────────────────────────────────────────────────────────────────
  Future<void> _sendChat(String text) async {
    if (text.trim().isEmpty) return;
    setState(() {
      _chatMessages.add(_ChatMessage(text: text.trim(), isUser: true));
      _aiThinking = true;
    });
    _chatController.clear();
    _scrollChat();

    await Future.delayed(const Duration(milliseconds: 900));
    final reply = _aiReply(text.trim().toLowerCase());
    if (mounted) {
      setState(() {
        _chatMessages.add(_ChatMessage(text: reply, isUser: false));
        _aiThinking = false;
      });
      _scrollChat();
    }
  }

  void _scrollChat() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScroll.hasClients) {
        _chatScroll.animateTo(
          _chatScroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _aiReply(String input) {
    if (input.contains('bleeding') || input.contains('blood')) {
      return '🩸 **Heavy Bleeding:**\n1. Apply firm direct pressure with a clean cloth.\n2. Do NOT lift the cloth to check — keep pressing.\n3. Raise the injured limb above heart level if possible.\n4. Call emergency services if bleeding doesn\'t slow.';
    } else if (input.contains('cpr') || input.contains('heart')) {
      return '❤️ **CPR Basics:**\n1. Call emergency services first.\n2. Push hard & fast in the center of the chest — 100-120 per minute.\n3. Allow full chest recoil between compressions.\n4. Continue until help arrives or person responds.';
    } else if (input.contains('fall') || input.contains('fell')) {
      return '🤕 **After a Fall:**\n1. Do NOT move the person if you suspect a spine injury.\n2. Check responsiveness and breathing.\n3. Keep them warm and calm.\n4. Call emergency services immediately.';
    } else if (input.contains('chok') || input.contains('breath')) {
      return '😮 **Choking — Heimlich Maneuver:**\n1. Stand behind the person, lean them slightly forward.\n2. Give 5 sharp back blows between shoulder blades.\n3. Give 5 abdominal thrusts (just above navel).\n4. Alternate until object is dislodged or help arrives.';
    } else if (input.contains('burn')) {
      return '🔥 **Burns:**\n1. Cool with cool (not cold) running water for 10–20 min.\n2. Do NOT use ice, butter, or toothpaste.\n3. Cover loosely with a sterile bandage.\n4. Seek medical help for large or deep burns.';
    } else if (input.contains('stroke') || input.contains('face droop')) {
      return '🧠 **Stroke — FAST Test:**\n• **F**ace drooping?\n• **A**rm weakness?\n• **S**peech difficulty?\n• **T**ime to call emergency services immediately!\nDo NOT give food or water.';
    } else if (input.contains('hospital') || input.contains('near')) {
      final count = _hospitals.length;
      if (count > 0) {
        return '🏥 I found **$count hospitals** nearby. Tap the "Nearby Hospitals" section on your dashboard to see the list and navigate to any of them.';
      }
      return '🏥 I\'m still fetching nearby hospitals. Check the "Nearby Hospitals" panel on your dashboard.';
    } else if (input.contains('contact') || input.contains('emergency contact')) {
      final cnt = _profile?.contacts.length ?? 0;
      return cnt > 0
          ? '📞 You have **$cnt emergency contact${cnt > 1 ? 's' : ''}** saved. In an SOS, they\'ll all be alerted automatically with your GPS location.'
          : '📞 You haven\'t added emergency contacts yet. Tap "Contacts" on the dashboard to add them now.';
    } else if (input.contains('sos') || input.contains('help me') || input.contains('emergency')) {
      return '🚨 **To trigger an SOS:** Hold the red SOS button on the dashboard for 1 second, or say "Help Me" via voice trigger. A 10-second cancel countdown will start — if not cancelled, all your emergency contacts will be alerted with your GPS location.';
    } else if (input.contains('blood group') || input.contains('blood type')) {
      final bg = _profile?.bloodGroup;
      return bg != null && bg.isNotEmpty
          ? '🩺 Your blood group is **$bg**. This is automatically included in your emergency alerts.'
          : '🩺 Your blood group isn\'t set yet. Go to Profile Setup to add it.';
    } else if (input.contains('allerg')) {
      final a = _profile?.allergies;
      return a != null && a.isNotEmpty
          ? '⚠️ Your allergies: **$a**. Emergency responders are notified of this in your SOS alerts.'
          : '⚠️ No allergies recorded. You can add them in your profile.';
    } else if (input.contains('hello') || input.contains('hi') || input.contains('hey')) {
      return '👋 Hello! I\'m your LifeLine 360 AI assistant. Ask me about first aid, your medical info, or how to use emergency features. How can I help?';
    } else {
      return '🤖 I\'m here to help with first aid and emergency guidance. Try asking me about:\n• CPR or bleeding\n• What to do after a fall\n• Nearby hospitals\n• Your emergency contacts\n• SOS button usage';
    }
  }

  // Construct battery dynamic widget
  Widget _buildBatteryWidget() {
    IconData icon;
    Color color;
    if (_batteryLevel > 75) {
      icon = Icons.battery_full_rounded;
      color = AppColors.safe;
    } else if (_batteryLevel > 35) {
      icon = Icons.battery_charging_full_rounded;
      color = AppColors.amberInfo;
    } else {
      icon = Icons.battery_alert_rounded;
      color = AppColors.danger;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(
            '$_batteryLevel%',
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name =
        _profile?.name.isNotEmpty == true ? _profile!.name : 'there';

    // Accessibility high-contrast background override
    final bgGradient = _elderMode
        ? const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF000000), Color(0xFF0C0E12)],
          )
        : AppColors.bgGradient;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: bgGradient),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
            children: [
              // ── Tailwind & React Bits Senior Header ─────────────────────────
              SeniorHeader(
                userName: name,
                seniorMode: _elderMode,
                onSeniorModeChanged: (val) => setState(() => _elderMode = val),
              ),
              const SizedBox(height: 16),


              const SizedBox(height: 16),

              // ── Critical Battery Alert Banner ──────────────────────────────────
              if (_batteryWarningTriggered)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: GlassCard(
                    tint: AppColors.dangerDim.withValues(alpha: 0.5),
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Icon(Icons.battery_alert, color: AppColors.danger, size: 22),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('CRITICAL BATTERY ALERT', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.danger)),
                              Text('Emergency contacts have been notified with your GPS coordinates.', style: TextStyle(fontSize: 12, color: AppColors.textPrimary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // ── Senior Pulsating SOS Button ──────────────────────────────────────────────
              Center(
                child: SeniorSosButton(
                  seniorMode: _elderMode,
                  onTriggered: () => _startEmergency('manual'),
                ),
              ),


              const SizedBox(height: 20),

              // ── PROMINENT TOP EMERGENCY QUICK FEATURE BAR ─────────────────
              GlassCard(
                tint: AppColors.safe.withValues(alpha: 0.1),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.shield_rounded, color: AppColors.safe, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'EMERGENCY ASSISTANT & SENSORS',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const CprAssistantScreen()),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.danger,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 3,
                            ),
                            icon: const Icon(Icons.record_voice_over, size: 16),
                            label: const Text(
                              'Spoken CPR',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const SensorTestScreen()),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.amberInfo,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 3,
                            ),
                            icon: const Icon(Icons.sensors, size: 16),
                            label: const Text(
                              'Sensor Test',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const SymptomTriageScreen()),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0891B2),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 3,
                            ),
                            icon: const Icon(Icons.health_and_safety_rounded, size: 16),
                            label: const Text(
                              'Symptom Check',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const MedicalIdQrScreen()),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF16A34A),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 3,
                            ),
                            icon: const Icon(Icons.qr_code_rounded, size: 16),
                            label: const Text(
                              'Medical ID QR',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              Center(
                child: Text(
                  _elderMode
                      ? '⚠️ PRESS AND HOLD FOR 1 SECOND FOR EMERGENCY HELP'
                      : 'Press and hold for 1 second to alert your contacts',
                  style: TextStyle(
                    color: _elderMode ? Colors.white : AppColors.textMuted,
                    fontSize: _elderMode ? 16 : 13,
                    fontWeight: _elderMode ? FontWeight.w900 : FontWeight.normal,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 24),

              // ── Safety Check-In Tracker Widget ─────────────────────────────
              _SectionHeader(title: 'Safety Check-In', elderMode: _elderMode),
              const SizedBox(height: 10),
              GlassCard(
                tint: _elderMode ? Colors.black : AppColors.safeDim.withValues(alpha: 0.15),
                padding: EdgeInsets.all(_elderMode ? 20 : 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: _elderMode ? 52 : 42,
                          height: _elderMode ? 52 : 42,
                          decoration: BoxDecoration(
                              color: AppColors.safe.withValues(alpha: 0.15),
                              shape: BoxShape.circle),
                          child: Icon(Icons.verified_user_outlined, color: AppColors.safe, size: _elderMode ? 26 : 20),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Safety Check-In Timer',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: _elderMode ? 18 : 14,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'Auto-SOS if not reset before time out',
                                style: TextStyle(
                                  color: _elderMode ? Colors.white70 : AppColors.textSecondary,
                                  fontSize: _elderMode ? 14 : 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _formatCheckInTime(),
                          style: TextStyle(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w900,
                              fontSize: _elderMode ? 32 : 22,
                              fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.safe,
                          foregroundColor: AppColors.bgDeep,
                          padding: EdgeInsets.symmetric(vertical: _elderMode ? 18 : 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: _elderMode ? const BorderSide(color: Colors.white, width: 2) : BorderSide.none,
                          ),
                        ),
                        onPressed: _resetCheckIn,
                        icon: Icon(Icons.check_circle_outline_rounded, size: _elderMode ? 22 : 18),
                        label: Text(
                          'I AM SAFE — RESET TIMER',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: _elderMode ? 16 : 13,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Quick Actions Grid ──────────────────────────────
              _SectionHeader(title: 'Quick Actions', elderMode: _elderMode),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: _elderMode ? 1.15 : 1.45,
                children: [
                  _QuickTile(
                    icon: Icons.mic_rounded,
                    label: 'Voice trigger',
                    sublabel: 'Say "Help me"',
                    color: AppColors.amberInfo,
                    elderMode: _elderMode,
                    onTap: () => _showVoiceSheet(context),
                  ),
                  _QuickTile(
                    icon: Icons.medication_rounded,
                    label: 'Medication',
                    sublabel: 'Daily schedules',
                    color: AppColors.safe,
                    elderMode: _elderMode,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MedicationScreen()),
                    ),
                  ),
                  _QuickTile(
                    icon: Icons.people_outline_rounded,
                    label: 'Caregiver Hub',
                    sublabel: 'Patients list',
                    color: const Color(0xFF9D7FF5),
                    elderMode: _elderMode,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CaregiverScreen()),
                    ),
                  ),
                  _QuickTile(
                    icon: Icons.history_rounded,
                    label: 'History',
                    sublabel: 'Past incidents',
                    color: AppColors.textSecondary,
                    elderMode: _elderMode,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const IncidentHistoryScreen()),
                    ),
                  ),
                  _QuickTile(
                    icon: Icons.sensors_rounded,
                    label: 'Sensor Test',
                    sublabel: 'Accel + Gyro live',
                    color: AppColors.safe,
                    elderMode: _elderMode,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SensorTestScreen()),
                    ),
                  ),
                  _QuickTile(
                    icon: Icons.health_and_safety_rounded,
                    label: 'Symptom Check',
                    sublabel: 'AI triage & advice',
                    color: const Color(0xFF0891B2),
                    elderMode: _elderMode,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SymptomTriageScreen()),
                    ),
                  ),
                  _QuickTile(
                    icon: Icons.medication_liquid_rounded,
                    label: 'Med Tracker',
                    sublabel: 'Dose reminders',
                    color: const Color(0xFF7C3AED),
                    elderMode: _elderMode,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MedicationTrackerScreen()),
                    ),
                  ),
                  _QuickTile(
                    icon: Icons.qr_code_rounded,
                    label: 'Medical ID',
                    sublabel: 'QR emergency card',
                    color: const Color(0xFF16A34A),
                    elderMode: _elderMode,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MedicalIdQrScreen()),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // ── Real-Time Location Radar Widget ─────────────────────────────
              _SectionHeader(title: 'Live Tracking Radar', elderMode: _elderMode),
              const SizedBox(height: 10),
              GlassCard(
                tint: _elderMode ? Colors.black : null,
                padding: EdgeInsets.all(_elderMode ? 18 : 14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        AnimatedBuilder(
                          animation: _radarController,
                          builder: (context, child) {
                            return Container(
                              width: _elderMode ? 52 : 44,
                              height: _elderMode ? 52 : 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.safe.withValues(alpha: 1.0 - _radarController.value),
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.safe.withValues(alpha: 0.2 + (1.0 - _radarController.value) * 0.8),
                                  ),
                                  child: Icon(Icons.radar, color: AppColors.safe, size: _elderMode ? 18 : 14),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'GPS Live Sharing',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: _elderMode ? 18 : 14,
                                  color: Colors.white,
                                ),
                              ),
                              Row(
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(color: AppColors.safe, shape: BoxShape.circle),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Caregiver linked & watching',
                                      style: TextStyle(
                                        color: _elderMode ? Colors.white70 : AppColors.textSecondary,
                                        fontSize: _elderMode ? 14 : 12,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (_currentPosition != null)
                          Flexible(
                            child: Text(
                              '🛰️ L1: ${_currentPosition!.latitude.toStringAsFixed(4)}, ${_currentPosition!.longitude.toStringAsFixed(4)}',
                              style: TextStyle(
                                color: AppColors.safe,
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w900,
                                fontSize: _elderMode ? 13 : 11,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                        else
                          Text(
                            '🛰️ Locating...',
                            style: TextStyle(
                              color: _elderMode ? Colors.white : AppColors.textMuted,
                              fontSize: _elderMode ? 14 : 12,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ══════════════════════════════════════════════════════════════
              //  NEARBY HOSPITALS
              // ══════════════════════════════════════════════════════════════
              _ExpandableSection(
                icon: Icons.local_hospital_rounded,
                iconColor: AppColors.danger,
                title: 'Nearby Hospitals',
                badge: _hospitals.isNotEmpty ? '${_hospitals.length} found' : null,
                expanded: _hospitalsExpanded,
                elderMode: _elderMode,
                onToggle: () =>
                    setState(() => _hospitalsExpanded = !_hospitalsExpanded),
                child: Column(
                  children: [
                    if (!_locationFetched && _loadingHospitals)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GlassCard(
                          tint: _elderMode ? Colors.black : null,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          child: Row(children: [
                            const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.amberInfo)),
                            const SizedBox(width: 12),
                            Text('Getting your location…',
                                style: TextStyle(
                                    color: _elderMode ? Colors.white : AppColors.textSecondary,
                                    fontSize: _elderMode ? 16 : 13)),
                          ]),
                        ),
                      )
                    else if (_locationFetched && _currentPosition != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GlassCard(
                          tint: _elderMode ? Colors.black : null,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          child: Row(children: [
                            const Icon(Icons.gps_fixed_rounded,
                                color: AppColors.safe, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              '${_currentPosition!.latitude.toStringAsFixed(4)}, ${_currentPosition!.longitude.toStringAsFixed(4)}',
                              style: TextStyle(
                                  color: _elderMode ? Colors.white : AppColors.textSecondary,
                                  fontSize: _elderMode ? 14 : 12,
                                  fontWeight: _elderMode ? FontWeight.bold : FontWeight.normal),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: _fetchLocationAndHospitals,
                              child: const Icon(Icons.refresh_rounded,
                                  color: AppColors.safe, size: 18),
                            ),
                          ]),
                        ),
                      ),

                    if (_loadingHospitals && _locationFetched)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                            child: CircularProgressIndicator(
                                color: AppColors.danger)),
                      )
                    else if (_hospitals.isEmpty && !_loadingHospitals)
                      GlassCard(
                        tint: _elderMode ? Colors.black : null,
                        child: Column(children: [
                          const Icon(Icons.location_off_rounded,
                              color: AppColors.textMuted, size: 32),
                          const SizedBox(height: 8),
                          Text('No hospitals found nearby',
                              style: TextStyle(color: _elderMode ? Colors.white : AppColors.textSecondary)),
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            onPressed: _fetchLocationAndHospitals,
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Retry'),
                            style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 10)),
                          ),
                        ]),
                      )
                    else
                      ..._hospitals.take(5).map((h) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _HospitalCard(
                                hospital: h,
                                elderMode: _elderMode,
                                onNavigate: () =>
                                    _mapsService.openMapAt(h.lat, h.lng)),
                          )),

                    if (_hospitals.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: TextButton.icon(
                          onPressed: () {
                            if (_currentPosition != null) {
                              _mapsService.navigateTo('hospitals near me');
                            }
                          },
                          icon: const Icon(Icons.open_in_new_rounded,
                              size: 14, color: AppColors.safe),
                          label: Text(
                            'View all on Google Maps',
                            style: TextStyle(
                              color: AppColors.safe,
                              fontSize: _elderMode ? 15 : 13,
                              fontWeight: _elderMode ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ══════════════════════════════════════════════════════════════
              //  EMERGENCY CONTACTS
              // ══════════════════════════════════════════════════════════════
              _ExpandableSection(
                icon: Icons.contacts_rounded,
                iconColor: AppColors.amberInfo,
                title: 'Emergency Contacts',
                badge: (_profile?.contacts.isNotEmpty == true)
                    ? '${_profile!.contacts.length} saved'
                    : null,
                expanded: _contactsExpanded,
                elderMode: _elderMode,
                onToggle: () =>
                    setState(() => _contactsExpanded = !_contactsExpanded),
                child: _profile == null
                    ? const Center(child: CircularProgressIndicator())
                    : _profile!.contacts.isEmpty
                        ? GlassCard(
                            tint: _elderMode ? Colors.black : null,
                            child: Column(children: [
                              const Icon(Icons.person_add_alt_1_rounded,
                                  color: AppColors.textMuted, size: 36),
                              const SizedBox(height: 8),
                              Text('No contacts added yet',
                                  style: TextStyle(
                                      color: _elderMode ? Colors.white : AppColors.textSecondary)),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                  onPressed: () =>
                                      Navigator.of(context).push(MaterialPageRoute(
                                          builder: (_) =>
                                              const ProfileSetupScreen())),
                                  icon: const Icon(Icons.add_rounded, size: 16),
                                  label: const Text('Add Contacts'),
                                  style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20, vertical: 10))),
                            ]),
                          )
                        : Column(
                            children: [
                              GlassCard(
                                tint: _elderMode ? Colors.black : AppColors.dangerDim.withValues(alpha: 0.3),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 10),
                                child: Row(children: [
                                  const Icon(Icons.info_outline_rounded,
                                      color: AppColors.amberInfo, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'All contacts auto-alerted via SMS/WhatsApp in SOS',
                                      style: TextStyle(
                                          color: _elderMode ? Colors.white : AppColors.textSecondary,
                                          fontSize: _elderMode ? 14 : 12,
                                          fontWeight: _elderMode ? FontWeight.bold : FontWeight.normal),
                                    ),
                                  ),
                                ]),
                              ),
                              const SizedBox(height: 10),
                              ..._profile!.contacts.map((c) => Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: _ContactCard(
                                      contact: c,
                                      elderMode: _elderMode,
                                      onWhatsAppAlert: () {
                                        final msg = _alertService.buildAlertMessage(
                                          profile: _profile!,
                                          emergencyType: 'Manual Alert',
                                          lat: _currentPosition?.latitude,
                                          lng: _currentPosition?.longitude,
                                          time: DateTime.now(),
                                        );
                                        _alertService.sendWhatsAppAlert(phone: c.phone, message: msg);
                                      },
                                    ),
                                  )),
                              TextButton.icon(
                                onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const ProfileSetupScreen())),
                                icon: const Icon(Icons.edit_rounded,
                                    size: 14, color: AppColors.safe),
                                label: Text(
                                  'Edit contacts',
                                  style: TextStyle(
                                    color: AppColors.safe,
                                    fontSize: _elderMode ? 15 : 13,
                                    fontWeight: _elderMode ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ],
                          ),
              ),

              const SizedBox(height: 16),

              // ══════════════════════════════════════════════════════════════
              //  AI SUPPORT CHAT
              // ══════════════════════════════════════════════════════════════
              _ExpandableSection(
                icon: Icons.smart_toy_rounded,
                iconColor: const Color(0xFF9D7FF5),
                title: 'AI Health Assistant',
                badge: 'Live',
                expanded: _aiExpanded,
                elderMode: _elderMode,
                onToggle: () =>
                    setState(() => _aiExpanded = !_aiExpanded),
                child: Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _SuggestionChip(
                              label: '🩸 Bleeding',
                              elderMode: _elderMode,
                              onTap: () => _sendChat('what to do for heavy bleeding')),
                          const SizedBox(width: 8),
                          _SuggestionChip(
                              label: '❤️ CPR',
                              elderMode: _elderMode,
                              onTap: () => _sendChat('how to do CPR')),
                          const SizedBox(width: 8),
                          _SuggestionChip(
                              label: '🏥 Hospitals',
                              elderMode: _elderMode,
                              onTap: () =>
                                  _sendChat('show me nearby hospitals')),
                          const SizedBox(width: 8),
                          _SuggestionChip(
                              label: '🔥 Burns',
                              elderMode: _elderMode,
                              onTap: () =>
                                  _sendChat('what to do for burns')),
                          const SizedBox(width: 8),
                          _SuggestionChip(
                              label: '🤕 Fall',
                              elderMode: _elderMode,
                              onTap: () =>
                                  _sendChat('what to do after a fall')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      child: Container(
                        height: 280,
                        decoration: BoxDecoration(
                          color: _elderMode ? Colors.black : AppColors.bgCard.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.06)),
                        ),
                        child: ListView.builder(
                          controller: _chatScroll,
                          padding: const EdgeInsets.all(14),
                          itemCount:
                              _chatMessages.length + (_aiThinking ? 1 : 0),
                          itemBuilder: (ctx, i) {
                            if (_aiThinking && i == _chatMessages.length) {
                              return const _TypingIndicator();
                            }
                            return _ChatBubble(msg: _chatMessages[i], elderMode: _elderMode);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _chatController,
                          style: TextStyle(fontSize: _elderMode ? 16 : 14),
                          decoration: InputDecoration(
                            hintText: 'Ask about first aid or emergency...',
                            hintStyle: TextStyle(
                                color: _elderMode ? Colors.white60 : AppColors.textMuted,
                                fontSize: _elderMode ? 15 : 13),
                            filled: true,
                            fillColor: AppColors.bgCardAlt,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadii.pill),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onSubmitted: _sendChat,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _sendChat(_chatController.text),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [Color(0xFF7C4FF5), Color(0xFF9D7FF5)],
                            ),
                          ),
                          child: const Icon(Icons.send_rounded,
                              color: Colors.white, size: 20),
                        ),
                      ),
                    ]),

                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const CprAssistantScreen()),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.danger,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          icon: const Icon(Icons.record_voice_over, size: 16),
                          label: const Text('Spoken CPR Assistant & 110 BPM Beat',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                        TextButton.icon(
                          onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const FirstAidScreen())),
                          icon: const Icon(Icons.medical_services_outlined,
                              size: 14, color: AppColors.safe),
                          label: Text(
                            'Open full first-aid guide',
                            style: TextStyle(
                              color: AppColors.safe,
                              fontSize: _elderMode ? 15 : 13,
                              fontWeight: _elderMode ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              GlassCard(
                tint: _elderMode ? Colors.black : null,
                child: Row(children: [
                  const Icon(Icons.shield_outlined,
                      color: AppColors.safe, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '24/7 Protection Active',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: _elderMode ? 16 : 14,
                            ),
                          ),
                          Text(
                            'Fall detection, active check-in & Live GPS tracking running',
                            style: TextStyle(
                              color: _elderMode ? Colors.white70 : AppColors.textSecondary,
                              fontSize: _elderMode ? 13 : 12,
                            ),
                          ),
                        ]),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showVoiceSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgSurface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.amberInfo.withValues(alpha: 0.15),
            ),
            child: const Icon(Icons.mic_rounded,
                color: AppColors.amberInfo, size: 36),
          ),
          const SizedBox(height: 16),
          Text(
            'Voice Trigger',
            style: TextStyle(fontSize: _elderMode ? 24 : 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Say "Help Me" loudly and clearly.\nThe app will detect the phrase and start the SOS countdown.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _elderMode ? Colors.white : AppColors.textSecondary,
              fontSize: _elderMode ? 16 : 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          GlassCard(
            tint: AppColors.bgCardAlt,
            child: Row(children: [
              const Icon(Icons.info_outline, color: AppColors.amberInfo, size: 16),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Voice detection requires microphone permission and runs in the background.',
                  style: TextStyle(
                    color: _elderMode ? Colors.white70 : AppColors.textMuted,
                    fontSize: _elderMode ? 13 : 12,
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _startEmergency('voice');
                  },
                  icon: const Icon(Icons.sos_rounded),
                  label: Text(
                    'Simulate Voice SOS',
                    style: TextStyle(fontSize: _elderMode ? 16 : 14, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.amberInfo,
                    foregroundColor: AppColors.bgDeep,
                    padding: EdgeInsets.symmetric(vertical: _elderMode ? 18 : 14),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Close',
                style: TextStyle(
                  fontSize: _elderMode ? 16 : 14,
                  fontWeight: _elderMode ? FontWeight.bold : FontWeight.normal,
                ),
              )),
        ]),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.safeDim.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.safe.withValues(alpha: 0.4)),
      ),
      child: const Row(children: [
        Icon(Icons.check_circle, color: AppColors.safe, size: 14),
        SizedBox(width: 6),
        Text('Safe',
            style: TextStyle(
                color: AppColors.safe,
                fontWeight: FontWeight.w700,
                fontSize: 12)),
      ]),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final bool elderMode;
  const _SectionHeader({required this.title, this.elderMode = false});
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(width: 3, height: elderMode ? 24 : 18, color: AppColors.safe,
          margin: const EdgeInsets.only(right: 10)),
      Text(
        title,
        style: TextStyle(
          fontSize: elderMode ? 20 : 16,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    ]);
  }
}

class _ExpandableSection extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? badge;
  final bool expanded;
  final bool elderMode;
  final VoidCallback onToggle;
  final Widget child;

  const _ExpandableSection({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.badge,
    required this.expanded,
    this.elderMode = false,
    required this.onToggle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      GestureDetector(
        onTap: onToggle,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: elderMode ? 18 : 14,
          ),
          decoration: BoxDecoration(
            color: elderMode ? Colors.black : AppColors.bgCard.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: elderMode ? iconColor.withValues(alpha: 0.6) : Colors.white.withValues(alpha: 0.06),
              width: elderMode ? 2 : 1,
            ),
          ),
          child: Row(children: [
            Container(
              width: elderMode ? 44 : 36,
              height: elderMode ? 44 : 36,
              decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: iconColor, size: elderMode ? 24 : 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: elderMode ? 18 : 15,
                  color: Colors.white,
                ),
              ),
            ),
            if (badge != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Text(badge!,
                    style: TextStyle(
                        color: iconColor,
                        fontSize: elderMode ? 13 : 11,
                        fontWeight: FontWeight.w700)),
              ),
            const SizedBox(width: 8),
            AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 250),
              child: const Icon(Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textMuted),
            ),
          ]),
        ),
      ),
      AnimatedCrossFade(
        firstChild: const SizedBox.shrink(),
        secondChild: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: child,
        ),
        crossFadeState:
            expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
        duration: const Duration(milliseconds: 280),
      ),
    ]);
  }
}

class _QuickTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;
  final Color color;
  final bool elderMode;
  final VoidCallback onTap;

  const _QuickTile({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.color,
    this.elderMode = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: elderMode ? Colors.black : null,
      onTap: onTap,
      padding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: elderMode ? 16 : 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: elderMode ? 40 : 32,
            height: elderMode ? 40 : 32,
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: elderMode ? 22 : 18),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: elderMode ? 16 : 13,
              color: Colors.white,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 1),
          Text(
            sublabel,
            style: TextStyle(
              color: elderMode ? Colors.white70 : AppColors.textSecondary,
              fontSize: elderMode ? 12 : 10,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _HospitalCard extends StatelessWidget {
  final Hospital hospital;
  final bool elderMode;
  final VoidCallback onNavigate;

  const _HospitalCard({
    required this.hospital,
    this.elderMode = false,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: elderMode ? Colors.black : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        Container(
          width: elderMode ? 46 : 40,
          height: elderMode ? 46 : 40,
          decoration: BoxDecoration(
              color: AppColors.dangerGlow,
              borderRadius: BorderRadius.circular(12)),
          child: Icon(Icons.local_hospital_rounded,
              color: AppColors.danger, size: elderMode ? 24 : 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              hospital.name,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: elderMode ? 16 : 14,
                color: Colors.white,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Row(children: [
              const Icon(Icons.straighten_rounded,
                  size: 11, color: AppColors.textMuted),
              const SizedBox(width: 3),
              Text(
                '${hospital.distanceKm.toStringAsFixed(1)} km',
                style: TextStyle(
                    color: AppColors.safe,
                    fontSize: elderMode ? 14 : 12,
                    fontWeight: FontWeight.w900),
              ),
              if (hospital.address.isNotEmpty) ...[
                const Text(' · ',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                Expanded(
                  child: Text(
                    hospital.address,
                    style: TextStyle(
                      color: elderMode ? Colors.white70 : AppColors.textMuted,
                      fontSize: elderMode ? 13 : 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ]),
          ]),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onNavigate,
          child: Container(
            width: elderMode ? 42 : 36,
            height: elderMode ? 42 : 36,
            decoration: BoxDecoration(
                color: AppColors.safe.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(Icons.navigation_rounded,
                color: AppColors.safe, size: elderMode ? 22 : 18),
          ),
        ),
      ]),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final EmergencyContact contact;
  final bool elderMode;
  final VoidCallback onWhatsAppAlert;
  const _ContactCard({
    required this.contact,
    this.elderMode = false,
    required this.onWhatsAppAlert,
  });

  @override
  Widget build(BuildContext context) {
    final colors = [
      AppColors.safe,
      AppColors.amberInfo,
      const Color(0xFF9D7FF5),
      AppColors.danger,
    ];
    final color = colors[contact.name.hashCode.abs() % colors.length];

    return GlassCard(
      tint: elderMode ? Colors.black : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        CircleAvatar(
          radius: elderMode ? 24 : 20,
          backgroundColor: color.withValues(alpha: 0.2),
          child: Text(
            contact.name.isNotEmpty ? contact.name[0].toUpperCase() : '?',
            style: TextStyle(
                color: color, fontWeight: FontWeight.w900, fontSize: elderMode ? 20 : 16),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              contact.name,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: elderMode ? 17 : 14,
                color: Colors.white,
              ),
            ),
            Text(
              '${contact.relation.isNotEmpty ? contact.relation : "Contact"} · ${contact.phone}',
              style: TextStyle(
                color: elderMode ? Colors.white70 : AppColors.textSecondary,
                fontSize: elderMode ? 14 : 12,
                fontWeight: elderMode ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ]),
        ),
        GestureDetector(
          onTap: onWhatsAppAlert,
          child: Container(
            padding: EdgeInsets.all(elderMode ? 10 : 8),
            decoration: BoxDecoration(
              color: const Color(0xFF25D366).withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF25D366).withValues(alpha: 0.4)),
            ),
            child: Icon(Icons.share, size: elderMode ? 18 : 14, color: const Color(0xFF25D366)),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.safe.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(color: AppColors.safe.withValues(alpha: 0.3)),
          ),
          child: Row(children: [
            const Icon(Icons.notifications_active_outlined,
                size: 12, color: AppColors.safe),
            const SizedBox(width: 4),
            Text('Auto-alert',
                style: TextStyle(
                  color: AppColors.safe,
                  fontSize: elderMode ? 11 : 10,
                  fontWeight: FontWeight.w700,
                )),
          ]),
        ),
      ]),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;
  _ChatMessage({required this.text, required this.isUser});
}

class _ChatBubble extends StatelessWidget {
  final _ChatMessage msg;
  final bool elderMode;
  const _ChatBubble({required this.msg, this.elderMode = false});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: msg.isUser
              ? AppColors.safe.withValues(alpha: 0.2)
              : AppColors.bgCardAlt.withValues(alpha: 0.9),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(msg.isUser ? 16 : 4),
            bottomRight: Radius.circular(msg.isUser ? 4 : 16),
          ),
          border: Border.all(
              color: msg.isUser
                  ? AppColors.safe.withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.06)),
        ),
        child: Text(
          msg.text,
          style: TextStyle(
              color: msg.isUser ? AppColors.safe : AppColors.textPrimary,
              fontSize: elderMode ? 15 : 13,
              fontWeight: elderMode ? FontWeight.bold : FontWeight.normal,
              height: 1.45),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();
  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.bgCardAlt.withValues(alpha: 0.9),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final delay = i * 0.2;
              final opacity = (((_c.value + delay) % 1.0)).clamp(0.2, 1.0);
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.textSecondary.withValues(alpha: opacity)),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  final String label;
  final bool elderMode;
  final VoidCallback onTap;
  const _SuggestionChip({required this.label, this.elderMode = false, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.bgCardAlt,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: elderMode ? 14 : 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
