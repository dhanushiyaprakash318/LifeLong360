import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../services/maps_service.dart';
import '../../models/incident_log.dart';

class IncidentHistoryScreen extends StatelessWidget {
  final String? patientUid;

  const IncidentHistoryScreen({super.key, this.patientUid});

  Color _getTriggerColor(String type) {
    switch (type) {
      case 'sos_button':
        return AppTheme.alertColor;
      case 'voice':
        return Colors.blue.shade700;
      case 'fall_detection':
        return Colors.orange.shade700;
      default:
        return Colors.grey;
    }
  }

  IconData _getTriggerIcon(String type) {
    switch (type) {
      case 'sos_button':
        return Icons.sos_rounded;
      case 'voice':
        return Icons.mic_rounded;
      case 'fall_detection':
        return Icons.sensors_rounded;
      default:
        return Icons.warning_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final firestoreService = FirestoreService();
    
    // Determine whose logs to show (specific patient or current user)
    final uid = patientUid ?? authProvider.currentUser?.uid;

    if (uid == null) {
      return const Center(child: Text('Please log in to view incident history.'));
    }

    return uid == null
        ? const Center(child: Text('User details unavailable.'))
        : StreamBuilder<List<IncidentLog>>(
            stream: firestoreService.getIncidentsStream(uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error loading logs: ${snapshot.error}'));
              }

              final incidents = snapshot.data ?? [];
              if (incidents.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10)],
                          ),
                          child: Icon(Icons.history_toggle_off_rounded, size: 54, color: Colors.grey.shade400),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'No Incidents Logged',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textColor),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Any SOS triggers, voice activations, or fall detection events will be logged here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16.0),
                itemCount: incidents.length,
                itemBuilder: (context, index) {
                  final log = incidents[index];
                  final formattedDate = DateFormat('MMMM dd, yyyy · hh:mm a').format(log.timestamp);
                  final MapsService mapsService = MapsService();

                  return Card(
                    margin: const EdgeInsets.only(bottom: 16.0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    elevation: 0,
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header (Trigger & Date)
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: _getTriggerColor(log.triggerType).withOpacity(0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _getTriggerIcon(log.triggerType),
                                  color: _getTriggerColor(log.triggerType),
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      log.triggerLabel,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textColor,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      formattedDate,
                                      style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                                    ),
                                  ],
                                ),
                              ),
                              // Resolved indicator
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: log.resolved
                                      ? const Color(0xFFDCFCE7)
                                      : const Color(0xFFFEE2E2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  log.resolved ? 'Resolved' : 'Active',
                                  style: TextStyle(
                                    color: log.resolved
                                        ? const Color(0xFF15803D)
                                        : AppTheme.alertColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),

                          // Location Address
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.location_on_outlined, size: 18, color: Colors.grey),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  log.address.isNotEmpty ? log.address : 'Coordinates: ${log.latitude.toStringAsFixed(4)}, ${log.longitude.toStringAsFixed(4)}',
                                  style: const TextStyle(fontSize: 13, color: AppTheme.textColor),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Response Time & Contacts
                          Row(
                            children: [
                              const Icon(Icons.timer_outlined, size: 18, color: Colors.grey),
                              const SizedBox(width: 8),
                              Text(
                                'Alert Dispatch: ${log.responseTimeSeconds}s',
                                style: const TextStyle(fontSize: 13, color: AppTheme.textColor),
                              ),
                            ],
                          ),
                          
                          if (log.contactsNotified.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.people_outline_rounded, size: 18, color: Colors.grey),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Notified: ${log.contactsNotified.join(", ")}',
                                    style: const TextStyle(fontSize: 13, color: AppTheme.textColor),
                                  ),
                                ),
                              ],
                            ),
                          ],

                          // Map view action
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (patientUid == null) // Only allow patients to mark their own resolved
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: Colors.grey.shade300),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  ),
                                  onPressed: () async {
                                    await firestoreService.resolveIncident(uid, log.id, !log.resolved);
                                  },
                                  child: Text(
                                    log.resolved ? 'Reopen Incident' : 'Mark Resolved',
                                    style: const TextStyle(fontSize: 12, color: AppTheme.textColor),
                                  ),
                                ),
                              if (patientUid == null) const SizedBox(width: 8),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                                  foregroundColor: AppTheme.primaryColor,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                ),
                                icon: const Icon(Icons.map_outlined, size: 16),
                                label: const Text('View Location', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                onPressed: () => mapsService.openMapAt(log.latitude, log.longitude),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
  }
}

// Add a private extension to get _db on FirestoreService or we can add it to FirestoreService.
extension on FirestoreService {
  // Let's add resolveIncident here using the public/private structure
  Future<void> resolveIncident(String uid, String incidentId, bool resolved) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('incidents')
        .doc(incidentId)
        .update({'resolved': resolved});
  }
}
