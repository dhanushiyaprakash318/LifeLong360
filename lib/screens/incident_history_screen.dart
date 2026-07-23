import 'package:flutter/material.dart';
import '../models/incident.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';

class IncidentHistoryScreen extends StatefulWidget {
  const IncidentHistoryScreen({super.key});

  @override
  State<IncidentHistoryScreen> createState() => _IncidentHistoryScreenState();
}

class _IncidentHistoryScreenState extends State<IncidentHistoryScreen> {
  final _storage = StorageService();
  List<Incident> _incidents = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _storage.loadIncidents();
    setState(() {
      _incidents = list;
      _isLoading = false;
    });
  }

  String _formatTime(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _labelFor(String type) {
    switch (type) {
      case 'fall_detected': return 'Possible fall detected';
      case 'voice': return 'Voice-triggered emergency';
      default: return 'Manual SOS';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      appBar: AppBar(
        title: const Text('Incident history'),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.bgGradient),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _incidents.isEmpty
                  ? const Center(
                      child: Text(
                        'No incidents recorded.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      itemCount: _incidents.length,
                      itemBuilder: (context, index) {
                        final incident = _incidents[index];
                        final isOngoing = incident.resolutionStatus == 'ongoing';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: GlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _labelFor(incident.type),
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: (isOngoing ? AppColors.amberInfo : AppColors.safe).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(AppRadii.pill),
                                        border: Border.all(
                                          color: (isOngoing ? AppColors.amberInfo : AppColors.safe).withOpacity(0.4),
                                        ),
                                      ),
                                      child: Text(
                                        isOngoing ? 'Ongoing' : 'Resolved',
                                        style: TextStyle(
                                          color: isOngoing ? AppColors.amberInfo : AppColors.safe,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _formatTime(incident.timestamp),
                                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                                ),
                                if (incident.latitude != null && incident.longitude != null) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on, color: AppColors.danger, size: 14),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${incident.latitude!.toStringAsFixed(5)}, ${incident.longitude!.toStringAsFixed(5)}',
                                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ],
                                if (incident.contactsNotified.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Contacts notified: ${incident.contactsNotified.join(', ')}',
                                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                  ),
                                ],
                                if (incident.aiSummary.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  const Divider(color: Colors.white10),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Summary:',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    incident.aiSummary,
                                    style: const TextStyle(color: AppColors.textSecondary, height: 1.4, fontSize: 13),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ),
    );
  }
}
