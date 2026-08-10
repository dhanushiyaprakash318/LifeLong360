import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../screens/home_dashboard_screen.dart';

class OnboardingWizardScreen extends StatefulWidget {
  const OnboardingWizardScreen({super.key});

  @override
  State<OnboardingWizardScreen> createState() => _OnboardingWizardScreenState();
}

class _OnboardingWizardScreenState extends State<OnboardingWizardScreen> {
  int _currentStep = 0;
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;

  // Permission statuses
  bool _locGranted = false;
  bool _notifGranted = false;
  bool _camGranted = false;
  bool _micGranted = false;
  bool _sensorGranted = false;
  bool _smsGranted = false;

  @override
  void initState() {
    super.initState();
    _checkInitialPermissions();
  }

  Future<void> _checkInitialPermissions() async {
    _locGranted = await Permission.location.isGranted;
    _notifGranted = await Permission.notification.isGranted;
    _camGranted = await Permission.camera.isGranted;
    _micGranted = await Permission.microphone.isGranted;
    _sensorGranted = await Permission.sensors.isGranted;
    _smsGranted = await Permission.sms.isGranted;
    if (mounted) setState(() {});
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 70,
      );
      if (pickedFile != null) {
        setState(() {
          _imageFile = File(pickedFile.path);
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  Future<void> _requestPermission(Permission permission, String type) async {
    final status = await permission.request();
    final isGranted = status.isGranted;
    setState(() {
      switch (type) {
        case 'location':
          _locGranted = isGranted;
          break;
        case 'notification':
          _notifGranted = isGranted;
          break;
        case 'camera':
          _camGranted = isGranted;
          break;
        case 'microphone':
          _micGranted = isGranted;
          break;
        case 'sensors':
          _sensorGranted = isGranted;
          break;
        case 'sms':
          _smsGranted = isGranted;
          break;
      }
    });
  }

  Future<void> _savePhotoAndProceed() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final profile = auth.userProfile;
    if (profile == null) return;

    setState(() => _isUploading = true);

    String photoBase64 = profile.photoUrl;
    if (_imageFile != null) {
      try {
        final bytes = await _imageFile!.readAsBytes();
        photoBase64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      } catch (e) {
        debugPrint('Error converting image to Base64: $e');
      }
    }

    // Save onboarding completion & photo Url
    final updated = profile.copyWith(
      photoUrl: photoBase64,
    );
    await auth.updateProfile(updated);

    if (mounted) {
      setState(() => _isUploading = false);
      setState(() => _currentStep = 1);
    }
  }

  void _finishOnboarding() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeDashboardScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            children: [
              // Header
              _buildHeader(),
              const SizedBox(height: 20),
              // Step progress line
              _buildStepIndicator(),
              const SizedBox(height: 32),
              // Step content
              Expanded(
                child: SingleChildScrollView(
                  child: _currentStep == 0 ? _buildPhotoStep() : _buildPermissionsStep(),
                ),
              ),
              const SizedBox(height: 24),
              // Navigation buttons
              _buildNavButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Personalize LifeLine',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: AppTheme.textColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _currentStep == 0
              ? 'Upload a profile photo so emergency contacts recognize you.'
              : 'Grant permissions to enable instant fall detection & alerts.',
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _buildStepIndicator() {
    return Row(
      children: List.generate(2, (i) {
        final active = i <= _currentStep;
        return Expanded(
          child: Container(
            height: 6,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: active ? AppTheme.primaryColor : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildPhotoStep() {
    return Column(
      children: [
        const SizedBox(height: 40),
        GestureDetector(
          onTap: () => _showImageSourceSheet(),
          child: Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    )
                  ],
                  border: Border.all(
                    color: AppTheme.primaryColor.withOpacity(0.4),
                    width: 4,
                  ),
                ),
                child: ClipOval(
                  child: _imageFile != null
                      ? Image.file(_imageFile!, fit: BoxFit.cover)
                      : const Center(
                          child: Icon(
                            Icons.add_a_photo_outlined,
                            size: 48,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: AppTheme.primaryColor,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.edit, color: Colors.white, size: 18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 48),
        const Text(
          'Add Profile Photo',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppTheme.textColor,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Emergency responders can identify you faster with an avatar.',
          style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select Profile Photo',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textColor),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppTheme.primaryColor),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppTheme.primaryColor),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionsStep() {
    return Column(
      children: [
        _permissionItem(
          icon: Icons.location_on_rounded,
          title: 'Location Services',
          subtitle: 'Required to share live location links with contacts and navigate to hospitals.',
          granted: _locGranted,
          onRequest: () => _requestPermission(Permission.location, 'location'),
        ),
        _permissionItem(
          icon: Icons.sms_rounded,
          title: 'Direct Emergency SMS',
          subtitle: 'Allows background sending of Google Maps location SMS to your emergency contacts.',
          granted: _smsGranted,
          onRequest: () => _requestPermission(Permission.sms, 'sms'),
        ),
        _permissionItem(
          icon: Icons.notifications_active_rounded,
          title: 'Notifications',
          subtitle: 'Displays active countdown alert and system warning status updates.',
          granted: _notifGranted,
          onRequest: () => _requestPermission(Permission.notification, 'notification'),
        ),
        _permissionItem(
          icon: Icons.camera_alt_rounded,
          title: 'Camera',
          subtitle: 'Used for taking profile photos directly.',
          granted: _camGranted,
          onRequest: () => _requestPermission(Permission.camera, 'camera'),
        ),
        _permissionItem(
          icon: Icons.mic_rounded,
          title: 'Microphone & Speech',
          subtitle: 'Permits voice-activated SOS keyword monitoring (e.g. saying "help").',
          granted: _micGranted,
          onRequest: () => _requestPermission(Permission.microphone, 'microphone'),
        ),
        _permissionItem(
          icon: Icons.sensors_rounded,
          title: 'Sensors / Accelerometer',
          subtitle: 'Enables real-time fall detection using the device accelerometer.',
          granted: _sensorGranted,
          onRequest: () => _requestPermission(Permission.sensors, 'sensors'),
        ),
      ],
    );
  }

  Widget _permissionItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool granted,
    required VoidCallback onRequest,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppTheme.primaryColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600, height: 1.3),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: onRequest,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: granted ? const Color(0xFF16A34A).withOpacity(0.12) : AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                granted ? 'Allowed' : 'Allow',
                style: TextStyle(
                  color: granted ? const Color(0xFF16A34A) : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavButtons() {
    if (_currentStep == 0) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppTheme.primaryColor, width: 2),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              onPressed: () => setState(() => _currentStep = 1),
              child: const Text(
                'Skip Photo',
                style: TextStyle(color: AppTheme.primaryColor, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              onPressed: _isUploading ? null : _savePhotoAndProceed,
              child: _isUploading
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                    )
                  : const Text(
                      'Continue',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ],
      );
    } else {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppTheme.primaryColor, width: 2),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              onPressed: () => setState(() => _currentStep = 0),
              child: const Text(
                'Back',
                style: TextStyle(color: AppTheme.primaryColor, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              onPressed: _finishOnboarding,
              child: const Text(
                'Get Started',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      );
    }
  }
}
