import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/user_profile.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class MedicalProfileScreen extends StatefulWidget {
  const MedicalProfileScreen({super.key});

  @override
  State<MedicalProfileScreen> createState() => _MedicalProfileScreenState();
}

class _MedicalProfileScreenState extends State<MedicalProfileScreen> {
  final _bloodGroupController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _conditionsController = TextEditingController();
  final _medicationsController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  
  bool _isLoading = true;
  bool _isSaving = false;
  UserProfile? _profile;
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final uid = authProvider.currentUser?.uid;
    if (uid != null) {
      _profile = await _firestoreService.getUserProfile(uid);
      if (_profile != null) {
        _bloodGroupController.text = _profile!.bloodGroup;
        _allergiesController.text = _profile!.allergies;
        _conditionsController.text = _profile!.medicalConditions;
        _medicationsController.text = _profile!.medications;
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveProfile() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final uid = authProvider.currentUser?.uid;

    if (!_formKey.currentState!.validate() || uid == null) return;

    setState(() => _isSaving = true);

    try {
      final existingProfile = _profile;

      final updatedProfile = UserProfile(
        uid: uid,
        name: existingProfile?.name ?? authProvider.userProfile?.name ?? '',
        email: existingProfile?.email ?? authProvider.userProfile?.email ?? '',
        phone: existingProfile?.phone ?? authProvider.userProfile?.phone ?? '',
        age: existingProfile?.age ?? authProvider.userProfile?.age ?? 0,
        homeAddress: existingProfile?.homeAddress ?? authProvider.userProfile?.homeAddress ?? '',
        photoUrl: existingProfile?.photoUrl ?? authProvider.userProfile?.photoUrl ?? '',
        bloodGroup: _bloodGroupController.text.trim(),
        allergies: _allergiesController.text.trim(),
        medicalConditions: _conditionsController.text.trim(),
        medications: _medicationsController.text.trim(),
        createdAt: existingProfile?.createdAt,
      );

      if (existingProfile != null) {
        await _firestoreService.updateUserProfile(updatedProfile);
      } else {
        await _firestoreService.createUserProfile(updatedProfile);
      }

      // Refresh the in-memory profile in the provider
      await authProvider.refreshProfile();

      if (mounted) {
        setState(() {
          _isSaving = false;
          _profile = updatedProfile;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Profile saved successfully!'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to save: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Medical Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Emergency responders will use this information.',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
                const SizedBox(height: 30),
                CustomTextField(
                  controller: _bloodGroupController,
                  labelText: 'Blood Group',
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  controller: _allergiesController,
                  labelText: 'Allergies',
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  controller: _conditionsController,
                  labelText: 'Medical Conditions',
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  controller: _medicationsController,
                  labelText: 'Medications',
                ),
                const SizedBox(height: 40),
                CustomButton(
                  text: 'Save Profile',
                  isLoading: _isSaving,
                  onPressed: _saveProfile,
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
