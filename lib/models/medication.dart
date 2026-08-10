import 'dart:convert';

enum MedicationFrequency { daily, twiceDaily, thriceDaily, weekly, asNeeded }

enum MedicationStatus { pending, taken, skipped, snoozed }

class MedicationDose {
  final String id;
  final String medicationId;
  final DateTime scheduledAt;
  MedicationStatus status;
  DateTime? respondedAt;

  MedicationDose({
    required this.id,
    required this.medicationId,
    required this.scheduledAt,
    this.status = MedicationStatus.pending,
    this.respondedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'medicationId': medicationId,
        'scheduledAt': scheduledAt.toIso8601String(),
        'status': status.name,
        'respondedAt': respondedAt?.toIso8601String(),
      };

  factory MedicationDose.fromJson(Map<String, dynamic> m) => MedicationDose(
        id: m['id'] ?? '',
        medicationId: m['medicationId'] ?? '',
        scheduledAt: DateTime.parse(m['scheduledAt']),
        status: MedicationStatus.values.firstWhere(
          (e) => e.name == m['status'],
          orElse: () => MedicationStatus.pending,
        ),
        respondedAt: m['respondedAt'] != null
            ? DateTime.parse(m['respondedAt'])
            : null,
      );
}

class Medication {
  final String id;
  final String name;
  final String dosage; // e.g. "500mg"
  final String instructions; // e.g. "After food"
  final MedicationFrequency frequency;
  final List<String> reminderTimes; // HH:mm strings e.g. ["08:00","20:00"]
  final String color; // hex color for the pill icon
  final bool isActive;
  final DateTime createdAt;

  Medication({
    required this.id,
    required this.name,
    this.dosage = '',
    this.instructions = '',
    this.frequency = MedicationFrequency.daily,
    this.reminderTimes = const ['08:00'],
    this.color = '#2563EB',
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Medication copyWith({
    String? name,
    String? dosage,
    String? instructions,
    MedicationFrequency? frequency,
    List<String>? reminderTimes,
    String? color,
    bool? isActive,
  }) =>
      Medication(
        id: id,
        name: name ?? this.name,
        dosage: dosage ?? this.dosage,
        instructions: instructions ?? this.instructions,
        frequency: frequency ?? this.frequency,
        reminderTimes: reminderTimes ?? this.reminderTimes,
        color: color ?? this.color,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dosage': dosage,
        'instructions': instructions,
        'frequency': frequency.name,
        'reminderTimes': reminderTimes,
        'color': color,
        'isActive': isActive,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Medication.fromJson(Map<String, dynamic> m) => Medication(
        id: m['id'] ?? '',
        name: m['name'] ?? '',
        dosage: m['dosage'] ?? '',
        instructions: m['instructions'] ?? '',
        frequency: MedicationFrequency.values.firstWhere(
          (e) => e.name == m['frequency'],
          orElse: () => MedicationFrequency.daily,
        ),
        reminderTimes: List<String>.from(m['reminderTimes'] ?? ['08:00']),
        color: m['color'] ?? '#2563EB',
        isActive: m['isActive'] ?? true,
        createdAt: m['createdAt'] != null
            ? DateTime.parse(m['createdAt'])
            : DateTime.now(),
      );

  static List<Medication> listFromJson(String raw) {
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => Medication.fromJson(e as Map<String, dynamic>)).toList();
  }

  static String listToJson(List<Medication> meds) =>
      jsonEncode(meds.map((m) => m.toJson()).toList());

  String get frequencyLabel {
    switch (frequency) {
      case MedicationFrequency.daily:
        return 'Once daily';
      case MedicationFrequency.twiceDaily:
        return 'Twice daily';
      case MedicationFrequency.thriceDaily:
        return '3× daily';
      case MedicationFrequency.weekly:
        return 'Weekly';
      case MedicationFrequency.asNeeded:
        return 'As needed';
    }
  }
}
