import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/medical_id.dart';
import '../services/storage_service.dart';
import '../providers/auth_provider.dart';
import 'package:provider/provider.dart';

class MedicalIdQrScreen extends StatefulWidget {
  const MedicalIdQrScreen({super.key});

  @override
  State<MedicalIdQrScreen> createState() => _MedicalIdQrScreenState();
}

class _MedicalIdQrScreenState extends State<MedicalIdQrScreen>
    with TickerProviderStateMixin {
  MedicalID _medicalId = MedicalID();
  bool _loading = true;
  bool _editing = false;

  late AnimationController _shimmerCtrl;

  // Edit controllers
  final _bloodTypeCtrl = TextEditingController();
  final _allergiesCtrl = TextEditingController();
  final _conditionsCtrl = TextEditingController();
  final _medicationsCtrl = TextEditingController();
  final _contactNameCtrl = TextEditingController();
  final _contactPhoneCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat();
    _loadData();
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    _bloodTypeCtrl.dispose();
    _allergiesCtrl.dispose();
    _conditionsCtrl.dispose();
    _medicationsCtrl.dispose();
    _contactNameCtrl.dispose();
    _contactPhoneCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final profile = auth.userProfile;

    // Pre-fill from profile if available
    MedicalID loaded = await StorageService().loadMedicalID();
    if (profile != null) {
      loaded = MedicalID(
        bloodType: loaded.bloodType.isNotEmpty ? loaded.bloodType : (profile.bloodGroup.isNotEmpty ? profile.bloodGroup : 'O+'),
        allergies: loaded.allergies != 'None' ? loaded.allergies : (profile.allergies.isNotEmpty ? profile.allergies : 'None'),
        medicalConditions: loaded.medicalConditions != 'None' ? loaded.medicalConditions : (profile.medicalConditions.isNotEmpty ? profile.medicalConditions : 'None'),
        medications: loaded.medications != 'None' ? loaded.medications : (profile.medications.isNotEmpty ? profile.medications : 'None'),
        emergencyContactName: loaded.emergencyContactName,
        emergencyContactPhone: loaded.emergencyContactPhone,
        emergencyNotes: loaded.emergencyNotes,
      );
    }

    setState(() {
      _medicalId = loaded;
      _loading = false;
    });
    _syncControllers();
  }

  void _syncControllers() {
    _bloodTypeCtrl.text = _medicalId.bloodType;
    _allergiesCtrl.text = _medicalId.allergies;
    _conditionsCtrl.text = _medicalId.medicalConditions;
    _medicationsCtrl.text = _medicalId.medications;
    _contactNameCtrl.text = _medicalId.emergencyContactName;
    _contactPhoneCtrl.text = _medicalId.emergencyContactPhone;
    _notesCtrl.text = _medicalId.emergencyNotes;
  }

  Future<void> _save() async {
    final updated = MedicalID(
      bloodType: _bloodTypeCtrl.text.trim(),
      allergies: _allergiesCtrl.text.trim(),
      medicalConditions: _conditionsCtrl.text.trim(),
      medications: _medicationsCtrl.text.trim(),
      emergencyContactName: _contactNameCtrl.text.trim(),
      emergencyContactPhone: _contactPhoneCtrl.text.trim(),
      emergencyNotes: _notesCtrl.text.trim(),
    );
    await StorageService().saveMedicalID(updated);
    setState(() {
      _medicalId = updated;
      _editing = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Medical ID saved!'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
    }
  }

  String get _qrData {
    return 'LIFELONG360 MEDICAL ID\n'
        '─────────────────────\n'
        'Blood Type: ${_medicalId.bloodType}\n'
        'Allergies: ${_medicalId.allergies}\n'
        'Conditions: ${_medicalId.medicalConditions}\n'
        'Medications: ${_medicalId.medications}\n'
        '─────────────────────\n'
        'Emergency Contact: ${_medicalId.emergencyContactName}\n'
        'Phone: ${_medicalId.emergencyContactPhone}\n'
        'Notes: ${_medicalId.emergencyNotes}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF16A34A)))
          : CustomScrollView(
              slivers: [
                _buildAppBar(),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: _editing ? _buildEditForm() : _buildViewMode(),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      pinned: true,
      backgroundColor: const Color(0xFF0F172A),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        '🆔 Medical ID Card',
        style: TextStyle(
            color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
      ),
      actions: [
        TextButton.icon(
          onPressed: () {
            if (_editing) {
              _save();
            } else {
              setState(() => _editing = true);
            }
          },
          icon: Icon(
            _editing ? Icons.save_rounded : Icons.edit_rounded,
            color: const Color(0xFF4ADE80),
            size: 18,
          ),
          label: Text(
            _editing ? 'Save' : 'Edit',
            style: const TextStyle(
              color: Color(0xFF4ADE80),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildViewMode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildQrCard(),
        const SizedBox(height: 24),
        _buildInfoCard(),
        const SizedBox(height: 20),
        _buildTipCard(),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildQrCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF064E3B), Color(0xFF065F46)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF16A34A).withOpacity(0.3),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.medical_information_rounded,
                  color: Color(0xFF4ADE80), size: 22),
              SizedBox(width: 8),
              Text(
                'DIGITAL MEDICAL ID',
                style: TextStyle(
                  color: Color(0xFF4ADE80),
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: QrImageView(
              data: _qrData,
              version: QrVersions.auto,
              size: 200,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          // Quick info chips
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _qrChip('🩸 ${_medicalId.bloodType}', const Color(0xFFDC2626)),
              if (_medicalId.allergies != 'None')
                _qrChip('⚠️ Allergies', const Color(0xFFD97706)),
              if (_medicalId.medicalConditions != 'None')
                _qrChip('💊 Conditions', const Color(0xFF7C3AED)),
              _qrChip(
                  '📞 ${_medicalId.emergencyContactName}', const Color(0xFF0891B2)),
            ],
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: _qrData));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Medical ID copied to clipboard'),
                backgroundColor: Color(0xFF16A34A),
              ));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: Colors.white.withOpacity(0.2), width: 1),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.copy_rounded, color: Colors.white70, size: 16),
                  SizedBox(width: 6),
                  Text(
                    'Copy Medical Info',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _qrChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Medical Information',
            style: TextStyle(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const Divider(color: Colors.white12, height: 24),
          _infoRow('🩸', 'Blood Type', _medicalId.bloodType, const Color(0xFFDC2626)),
          _infoRow('⚠️', 'Allergies', _medicalId.allergies, const Color(0xFFD97706)),
          _infoRow('🏥', 'Conditions', _medicalId.medicalConditions, const Color(0xFF7C3AED)),
          _infoRow('💊', 'Medications', _medicalId.medications, const Color(0xFF0891B2)),
          const Divider(color: Colors.white12, height: 24),
          _infoRow('👤', 'Emergency Contact', _medicalId.emergencyContactName, const Color(0xFF16A34A)),
          _infoRow('📞', 'Phone', _medicalId.emergencyContactPhone.isNotEmpty ? _medicalId.emergencyContactPhone : 'Not set', const Color(0xFF16A34A)),
          _infoRow('📝', 'Notes', _medicalId.emergencyNotes, Colors.white54),
        ],
      ),
    );
  }

  Widget _infoRow(String emoji, String label, String value, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 10),
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E3A5F),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2563EB).withOpacity(0.3)),
      ),
      child: const Row(
        children: [
          Icon(Icons.lightbulb_outline_rounded,
              color: Color(0xFF60A5FA), size: 22),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Show this QR code to paramedics or first responders. '
              'They can scan it to instantly see your critical medical information.',
              style: TextStyle(color: Color(0xFF93C5FD), fontSize: 12, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Medical Details', const Color(0xFF4ADE80)),
        _editField(_bloodTypeCtrl, 'Blood Type (e.g. O+)', Icons.bloodtype_rounded, const Color(0xFFDC2626)),
        _editField(_allergiesCtrl, 'Allergies', Icons.warning_rounded, const Color(0xFFD97706)),
        _editField(_conditionsCtrl, 'Medical Conditions', Icons.health_and_safety_rounded, const Color(0xFF7C3AED)),
        _editField(_medicationsCtrl, 'Current Medications', Icons.medication_rounded, const Color(0xFF0891B2)),
        const SizedBox(height: 20),
        _sectionHeader('Emergency Contact', const Color(0xFF4ADE80)),
        _editField(_contactNameCtrl, 'Contact Name', Icons.person_rounded, const Color(0xFF16A34A)),
        _editField(_contactPhoneCtrl, 'Phone Number', Icons.phone_rounded, const Color(0xFF16A34A)),
        _editField(_notesCtrl, 'Additional Notes', Icons.notes_rounded, Colors.white54, maxLines: 3),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _editing = false),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white24),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_rounded, color: Colors.white),
                label: const Text('Save Medical ID',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _sectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Text(
        title,
        style: TextStyle(
          color: color,
          fontSize: 15,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _editField(
    TextEditingController ctrl,
    String hint,
    IconData icon,
    Color iconColor, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        style: const TextStyle(color: Colors.white),
        maxLines: maxLines,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white38),
          prefixIcon: Icon(icon, color: iconColor, size: 20),
          filled: true,
          fillColor: const Color(0xFF1E293B),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: iconColor.withOpacity(0.7)),
          ),
        ),
      ),
    );
  }
}
