import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/medication.dart';
import '../services/storage_service.dart';

class MedicationTrackerScreen extends StatefulWidget {
  const MedicationTrackerScreen({super.key});

  @override
  State<MedicationTrackerScreen> createState() =>
      _MedicationTrackerScreenState();
}

class _MedicationTrackerScreenState extends State<MedicationTrackerScreen>
    with TickerProviderStateMixin {
  List<Medication> _medications = [];
  List<MedicationDose> _todaysDoses = [];
  bool _loading = true;
  late AnimationController _fadeCtrl;

  final List<String> _pillColors = [
    '#2563EB', '#DC2626', '#16A34A', '#9333EA',
    '#D97706', '#0891B2', '#E11D48', '#65A30D',
  ];

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _loadData();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final meds = await StorageService().loadMedications();
    setState(() {
      _medications = meds;
      _todaysDoses = _buildTodaysDoses(meds);
      _loading = false;
    });
    _fadeCtrl.forward();
  }

  List<MedicationDose> _buildTodaysDoses(List<Medication> meds) {
    final now = DateTime.now();
    final doses = <MedicationDose>[];
    for (final med in meds.where((m) => m.isActive)) {
      for (final time in med.reminderTimes) {
        final parts = time.split(':');
        final doseTime = DateTime(
            now.year, now.month, now.day,
            int.parse(parts[0]), int.parse(parts[1]));
        doses.add(MedicationDose(
          id: '${med.id}_$time',
          medicationId: med.id,
          scheduledAt: doseTime,
          status: MedicationStatus.pending,
        ));
      }
    }
    doses.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return doses;
  }

  Medication? _getMed(String id) =>
      _medications.where((m) => m.id == id).firstOrNull;

  Color _hexColor(String hex) {
    final val = hex.replaceAll('#', '');
    return Color(int.parse('FF$val', radix: 16));
  }

  int get _takenCount =>
      _todaysDoses.where((d) => d.status == MedicationStatus.taken).length;
  int get _totalCount => _todaysDoses.length;

  double get _progress =>
      _totalCount == 0 ? 0 : _takenCount / _totalCount;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF7C3AED)))
          : CustomScrollView(
              slivers: [
                _buildAppBar(),
                SliverToBoxAdapter(child: _buildProgressRing()),
                SliverToBoxAdapter(child: _buildTodaySection()),
                SliverToBoxAdapter(child: _buildMedicationsHeader()),
                _medications.isEmpty
                    ? SliverToBoxAdapter(child: _buildEmptyState())
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => _buildMedCard(_medications[i]),
                          childCount: _medications.length,
                        ),
                      ),
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddMedDialog,
        backgroundColor: const Color(0xFF7C3AED),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Add Medication',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 100,
      floating: true,
      pinned: true,
      backgroundColor: const Color(0xFF0F172A),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        title: const Text(
          '💊 Medication Tracker',
          style: TextStyle(
              color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF7C3AED), Color(0xFF1E1B4B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressRing() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E1B4B), Color(0xFF312E81)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            height: 80,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: _progress,
                  strokeWidth: 8,
                  backgroundColor: Colors.white.withOpacity(0.1),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF818CF8)),
                ),
                Text(
                  '${(_progress * 100).toInt()}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Today's Progress",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$_takenCount of $_totalCount doses taken',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  DateFormat('EEEE, d MMMM').format(DateTime.now()),
                  style: const TextStyle(
                    color: Color(0xFF818CF8),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodaySection() {
    if (_todaysDoses.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            "Today's Schedule",
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 12),
        ..._todaysDoses.map((dose) => _buildDoseCard(dose)),
      ],
    );
  }

  Widget _buildDoseCard(MedicationDose dose) {
    final med = _getMed(dose.medicationId);
    if (med == null) return const SizedBox.shrink();
    final color = _hexColor(med.color);
    final isPast = dose.scheduledAt.isBefore(DateTime.now());

    Color statusColor;
    IconData statusIcon;
    String statusLabel;
    switch (dose.status) {
      case MedicationStatus.taken:
        statusColor = const Color(0xFF16A34A);
        statusIcon = Icons.check_circle_rounded;
        statusLabel = 'Taken';
        break;
      case MedicationStatus.skipped:
        statusColor = const Color(0xFFDC2626);
        statusIcon = Icons.cancel_rounded;
        statusLabel = 'Skipped';
        break;
      case MedicationStatus.snoozed:
        statusColor = const Color(0xFFD97706);
        statusIcon = Icons.snooze_rounded;
        statusLabel = 'Snoozed';
        break;
      default:
        statusColor = isPast ? const Color(0xFFEA580C) : Colors.white54;
        statusIcon = isPast ? Icons.warning_rounded : Icons.schedule_rounded;
        statusLabel = isPast ? 'Missed' : 'Pending';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: dose.status == MedicationStatus.taken
              ? const Color(0xFF16A34A).withOpacity(0.4)
              : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.medication_rounded, color: color, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  med.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${med.dosage.isNotEmpty ? "${med.dosage} · " : ""}${DateFormat('h:mm a').format(dose.scheduledAt)}',
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                ),
              ],
            ),
          ),
          if (dose.status == MedicationStatus.pending) ...[
            _doseAction(
              icon: Icons.check_rounded,
              color: const Color(0xFF16A34A),
              label: 'Took it',
              onTap: () {
                setState(() => dose.status = MedicationStatus.taken);
                HapticFeedback.mediumImpact();
              },
            ),
            const SizedBox(width: 8),
            _doseAction(
              icon: Icons.close_rounded,
              color: const Color(0xFFDC2626),
              label: 'Skip',
              onTap: () =>
                  setState(() => dose.status = MedicationStatus.skipped),
            ),
          ] else
            Row(
              children: [
                Icon(statusIcon, color: statusColor, size: 18),
                const SizedBox(width: 4),
                Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _doseAction({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 3),
            Text(label,
                style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildMedicationsHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'My Medications',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '${_medications.where((m) => m.isActive).length} active',
            style: const TextStyle(color: Color(0xFF818CF8), fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildMedCard(Medication med) {
    final color = _hexColor(med.color);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color.withOpacity(0.8), color.withOpacity(0.4)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.medication_rounded,
                color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  med.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (med.dosage.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    med.dosage,
                    style: const TextStyle(color: Color(0xFF818CF8), fontSize: 13),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        med.frequencyLabel,
                        style: TextStyle(
                            color: color, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      med.reminderTimes.join(', '),
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline_rounded, color: Colors.red.shade300, size: 20),
            onPressed: () => _deleteMed(med),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: const Color(0xFF7C3AED).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.medication_rounded,
                color: Color(0xFF7C3AED), size: 44),
          ),
          const SizedBox(height: 16),
          const Text(
            'No medications added yet',
            style: TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tap the + button below to add your\nfirst medication reminder',
            style: TextStyle(color: Colors.white54, fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<void> _showAddMedDialog() async {
    final nameCtrl = TextEditingController();
    final dosageCtrl = TextEditingController();
    final instructCtrl = TextEditingController();
    MedicationFrequency freq = MedicationFrequency.daily;
    String selectedColor = _pillColors[0];
    final timeCtrl = TextEditingController(text: '08:00');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setModal) {
          return Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add Medication',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                _dialogField(nameCtrl, 'Medication Name', Icons.medication_rounded),
                const SizedBox(height: 12),
                _dialogField(dosageCtrl, 'Dosage (e.g. 500mg)', Icons.scale_rounded),
                const SizedBox(height: 12),
                _dialogField(instructCtrl, 'Instructions (e.g. After food)', Icons.info_outline_rounded),
                const SizedBox(height: 12),
                _dialogField(timeCtrl, 'Reminder Time (HH:mm)', Icons.access_time_rounded),
                const SizedBox(height: 16),
                const Text('Pill Color', style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _pillColors.map((c) {
                    final isSelected = c == selectedColor;
                    return GestureDetector(
                      onTap: () => setModal(() => selectedColor = c),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Color(int.parse('FF${c.replaceAll('#', '')}', radix: 16)),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: isSelected ? Colors.white : Colors.transparent,
                              width: 2.5),
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, color: Colors.white, size: 16)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (nameCtrl.text.trim().isEmpty) return;
                      final med = Medication(
                        id: 'med_${DateTime.now().millisecondsSinceEpoch}',
                        name: nameCtrl.text.trim(),
                        dosage: dosageCtrl.text.trim(),
                        instructions: instructCtrl.text.trim(),
                        frequency: freq,
                        reminderTimes: [
                          timeCtrl.text.trim().isEmpty ? '08:00' : timeCtrl.text.trim()
                        ],
                        color: selectedColor,
                      );
                      _medications.add(med);
                      await StorageService().saveMedications(_medications);
                      setState(() {
                        _todaysDoses = _buildTodaysDoses(_medications);
                      });
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7C3AED),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text(
                      'Save Medication',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  Widget _dialogField(
      TextEditingController ctrl, String hint, IconData icon) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38),
        prefixIcon: Icon(icon, color: const Color(0xFF818CF8), size: 20),
        filled: true,
        fillColor: const Color(0xFF0F172A),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF7C3AED)),
        ),
      ),
    );
  }

  Future<void> _deleteMed(Medication med) async {
    setState(() {
      _medications.removeWhere((m) => m.id == med.id);
      _todaysDoses = _buildTodaysDoses(_medications);
    });
    await StorageService().saveMedications(_medications);
  }
}
