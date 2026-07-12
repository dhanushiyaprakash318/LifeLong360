import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../dashboard/home_screen.dart';
import 'login_screen.dart';
import 'onboarding_wizard_screen.dart';
import '../../services/firestore_service.dart';
import '../../models/contact.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  int _currentStep = 0;

  // Step 1 — Account
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Step 2 — Personal
  final _ageController = TextEditingController();
  final _addressController = TextEditingController();
  String _bloodGroup = '';
  static const _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];

  // Step 3 — Medical
  final _conditionsController = TextEditingController();
  final _medicationsController = TextEditingController();
  final _allergiesController = TextEditingController();

  // Step 4 — Emergency Contact
  final _ecNameController = TextEditingController();
  final _ecPhoneController = TextEditingController();
  final _ecRelationController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _ageController.dispose();
    _addressController.dispose();
    _conditionsController.dispose();
    _medicationsController.dispose();
    _allergiesController.dispose();
    _ecNameController.dispose();
    _ecPhoneController.dispose();
    _ecRelationController.dispose();
    super.dispose();
  }

  Future<void> _submitRegistration() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final error = await auth.signUp(
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      age: int.tryParse(_ageController.text.trim()) ?? 0,
      bloodGroup: _bloodGroup,
      medicalConditions: _conditionsController.text.trim(),
      allergies: _allergiesController.text.trim(),
      medications: _medicationsController.text.trim(),
      homeAddress: _addressController.text.trim(),
    );

    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppTheme.alertColor),
      );
    } else {
      // Also add emergency contact from Step 4 to the database
      if (_ecNameController.text.isNotEmpty && _ecPhoneController.text.isNotEmpty) {
        try {
          await FirestoreService().addContact(
            auth.currentUser!.uid,
            EmergencyContact(
              id: '',
              name: _ecNameController.text.trim(),
              phone: _ecPhoneController.text.trim(),
              relation: _ecRelationController.text.trim(),
            ),
          );
        } catch (e) {
          debugPrint('Error saving initial contact: $e');
        }
      }

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const OnboardingWizardScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            _buildHeader(),
            // Stepper indicator
            _buildStepIndicator(),
            // Form content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Form(
                  key: _formKey,
                  child: _buildCurrentStep(),
                ),
              ),
            ),
            // Bottom buttons
            _buildNavButtons(authProvider),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Row(
        children: [
          if (_currentStep > 0)
            GestureDetector(
              onTap: () => setState(() => _currentStep--),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 8,
                    )
                  ],
                ),
                child: const Icon(Icons.arrow_back, size: 22, color: AppTheme.textColor),
              ),
            )
          else
            GestureDetector(
              onTap: () => Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => const LoginScreen())),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8)
                  ],
                ),
                child: const Icon(Icons.close, size: 22, color: AppTheme.textColor),
              ),
            ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Create Account',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textColor,
                  ),
                ),
                Text(
                  _stepLabels[_currentStep],
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  final _stepLabels = [
    'Step 1 of 4 — Account Details',
    'Step 2 of 4 — Personal Info',
    'Step 3 of 4 — Medical Details',
    'Step 4 of 4 — Emergency Contact',
  ];

  Widget _buildStepIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: List.generate(4, (i) {
          final isActive = i <= _currentStep;
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 5,
              decoration: BoxDecoration(
                color: isActive ? AppTheme.primaryColor : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildStep1();
      case 1:
        return _buildStep2();
      case 2:
        return _buildStep3();
      case 3:
        return _buildStep4();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        _sectionIcon(Icons.person_outline, 'Your Account'),
        const SizedBox(height: 24),
        CustomTextField(
          controller: _nameController,
          labelText: 'Full Name',
          validator: (v) => v == null || v.isEmpty ? 'Enter your name' : null,
        ),
        const SizedBox(height: 16),
        CustomTextField(
          controller: _phoneController,
          labelText: 'Phone Number',
          keyboardType: TextInputType.phone,
          validator: (v) => v == null || v.isEmpty ? 'Enter your phone' : null,
        ),
        const SizedBox(height: 16),
        CustomTextField(
          controller: _emailController,
          labelText: 'Email Address',
          keyboardType: TextInputType.emailAddress,
          validator: (v) => v == null || v.isEmpty ? 'Enter your email' : null,
        ),
        const SizedBox(height: 16),
        CustomTextField(
          controller: _passwordController,
          labelText: 'Password',
          obscureText: true,
          validator: (v) =>
              v != null && v.length < 6 ? 'Minimum 6 characters' : null,
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        _sectionIcon(Icons.badge_outlined, 'Personal Information'),
        const SizedBox(height: 24),
        CustomTextField(
          controller: _ageController,
          labelText: 'Age',
          keyboardType: TextInputType.number,
          validator: (v) => v == null || v.isEmpty ? 'Enter your age' : null,
        ),
        const SizedBox(height: 16),
        CustomTextField(
          controller: _addressController,
          labelText: 'Home Address',
          validator: (v) => v == null || v.isEmpty ? 'Enter your address' : null,
        ),
        const SizedBox(height: 16),
        _buildBloodGroupPicker(),
      ],
    );
  }

  Widget _buildBloodGroupPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Blood Group',
          style: TextStyle(fontSize: 16, color: AppTheme.textColor, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _bloodGroups.map((bg) {
            final selected = _bloodGroup == bg;
            return GestureDetector(
              onTap: () => setState(() => _bloodGroup = bg),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? AppTheme.primaryColor : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? AppTheme.primaryColor : Colors.grey.shade300,
                  ),
                ),
                child: Text(
                  bg,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: selected ? Colors.white : AppTheme.textColor,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        _sectionIcon(Icons.medical_information_outlined, 'Medical Details'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.healthCardBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: AppTheme.primaryColor, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'This information will be shared with emergency responders.',
                  style: TextStyle(fontSize: 13, color: AppTheme.primaryColor),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        CustomTextField(
          controller: _conditionsController,
          labelText: 'Medical Conditions (e.g. Diabetes, Asthma, BP)',
        ),
        const SizedBox(height: 16),
        CustomTextField(
          controller: _medicationsController,
          labelText: 'Current Medications',
        ),
        const SizedBox(height: 16),
        CustomTextField(
          controller: _allergiesController,
          labelText: 'Allergies',
        ),
      ],
    );
  }

  Widget _buildStep4() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        _sectionIcon(Icons.contacts_outlined, 'Emergency Contact'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFDE2E4),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppTheme.alertColor, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'This person will receive SOS alerts when you need help.',
                  style: TextStyle(fontSize: 13, color: AppTheme.alertColor),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        CustomTextField(
          controller: _ecNameController,
          labelText: 'Contact Name',
          validator: (v) => v == null || v.isEmpty ? 'Enter contact name' : null,
        ),
        const SizedBox(height: 16),
        CustomTextField(
          controller: _ecPhoneController,
          labelText: 'Contact Phone Number',
          keyboardType: TextInputType.phone,
          validator: (v) => v == null || v.isEmpty ? 'Enter phone number' : null,
        ),
        const SizedBox(height: 16),
        CustomTextField(
          controller: _ecRelationController,
          labelText: 'Relationship (e.g. Son, Daughter)',
        ),
        const SizedBox(height: 20),
        const Text(
          'You can add more emergency contacts later from the app.',
          style: TextStyle(fontSize: 13, color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _sectionIcon(IconData icon, String label) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppTheme.primaryColor, size: 22),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.textColor,
          ),
        ),
      ],
    );
  }

  Widget _buildNavButtons(AuthProvider authProvider) {
    final isLastStep = _currentStep == 3;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: CustomButton(
        text: isLastStep ? 'Create Account' : 'Continue',
        isLoading: authProvider.isLoading,
        onPressed: () async {
          if (!_formKey.currentState!.validate()) return;
          if (isLastStep) {
            await _submitRegistration();
          } else {
            setState(() => _currentStep++);
          }
        },
      ),
    );
  }
}
