import 'package:flutter/material.dart';
import '../models/user_profile.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import 'home_dashboard_screen.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});
  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _storage = StorageService();
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _allergiesCtrl = TextEditingController();
  final _conditionsCtrl = TextEditingController();
  final _medsCtrl = TextEditingController();
  String _bloodGroup = 'O+';
  final List<EmergencyContact> _contacts = [];
  final _contactNameCtrl = TextEditingController();
  final _contactPhoneCtrl = TextEditingController();
  final _contactRelationCtrl = TextEditingController();
  final _bloodGroups = const ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'];

  void _addContact() {
    if (_contactNameCtrl.text.isEmpty || _contactPhoneCtrl.text.isEmpty) return;
    setState(() {
      _contacts.add(EmergencyContact(
          name: _contactNameCtrl.text, phone: _contactPhoneCtrl.text, relation: _contactRelationCtrl.text));
      _contactNameCtrl.clear();
      _contactPhoneCtrl.clear();
      _contactRelationCtrl.clear();
    });
  }

  Future<void> _finish() async {
    final profile = UserProfile(
      name: _nameCtrl.text,
      age: int.tryParse(_ageCtrl.text) ?? 0,
      bloodGroup: _bloodGroup,
      allergies: _allergiesCtrl.text,
      conditions: _conditionsCtrl.text,
      medications: _medsCtrl.text,
      contacts: _contacts,
    );
    await _storage.saveProfile(profile);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeDashboardScreen()));
  }

  InputDecoration _dec(String label) => InputDecoration(labelText: label);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.bgGradient),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
            children: [
              const Text('Set up your profile', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text('This is what responders see first in an emergency.',
                  style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 24),
              GlassCard(
                child: Column(
                  children: [
                    TextField(controller: _nameCtrl, decoration: _dec('Full name')),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                          child: TextField(
                              controller: _ageCtrl, keyboardType: TextInputType.number, decoration: _dec('Age'))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _bloodGroup,
                          decoration: _dec('Blood group'),
                          dropdownColor: AppColors.bgCardAlt,
                          items: _bloodGroups.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                          onChanged: (v) => setState(() => _bloodGroup = v ?? _bloodGroup),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    TextField(controller: _allergiesCtrl, decoration: _dec('Allergies')),
                    const SizedBox(height: 14),
                    TextField(controller: _conditionsCtrl, decoration: _dec('Existing conditions')),
                    const SizedBox(height: 14),
                    TextField(controller: _medsCtrl, decoration: _dec('Current medications')),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text('Emergency contacts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              GlassCard(
                child: Column(
                  children: [
                    TextField(controller: _contactNameCtrl, decoration: _dec('Name')),
                    const SizedBox(height: 12),
                    TextField(
                        controller: _contactPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: _dec('Phone number')),
                    const SizedBox(height: 12),
                    TextField(controller: _contactRelationCtrl, decoration: _dec('Relation (e.g. Daughter)')),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(onPressed: _addContact, icon: const Icon(Icons.add), label: const Text('Add contact')),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ..._contacts.map((c) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(children: [
                        const CircleAvatar(backgroundColor: AppColors.safeDim, child: Icon(Icons.person, color: Colors.white)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text('${c.relation} · ${c.phone}',
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                            ],
                          ),
                        ),
                      ]),
                    ),
                  )),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _finish,
                child: const Padding(padding: EdgeInsets.symmetric(vertical: 4), child: Text('Save & continue')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
