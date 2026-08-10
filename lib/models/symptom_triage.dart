// Symptom triage data model

enum TriageSeverity { critical, urgent, mild, monitor }

class SymptomEntry {
  final String id;
  final String symptomText;
  final TriageSeverity severity;
  final String verdict; // Short headline
  final String advice; // Detailed spoken advice
  final List<String> redFlags; // Warning signs to watch
  final String action; // Immediate action to take
  final DateTime timestamp;

  const SymptomEntry({
    required this.id,
    required this.symptomText,
    required this.severity,
    required this.verdict,
    required this.advice,
    required this.redFlags,
    required this.action,
    required this.timestamp,
  });
}

// Local triage rule engine — returns severity + advice from keyword matching
class TriageEngine {
  static TriageResult evaluate(String input) {
    final text = input.toLowerCase();

    // CRITICAL — Life threatening
    if (_matchAny(text, [
      'chest pain', 'heart attack', 'not breathing', 'unconscious',
      'unresponsive', 'no pulse', 'severe bleeding', 'stroke',
      'face drooping', 'arm weakness', 'slurred speech', 'seizure',
      'can\'t breathe', 'choking', 'anaphylaxis', 'allergic reaction severe',
      'overdose', 'poisoning', 'deep wound', 'arterial bleed',
    ])) {
      return TriageResult(
        severity: TriageSeverity.critical,
        verdict: '🔴 CRITICAL — Call Emergency Services NOW',
        advice:
            'This is a life-threatening emergency. Call 112 or 911 immediately. '
            'Do not wait. If the person is unconscious and not breathing, start CPR. '
            '30 chest compressions to 2 rescue breaths. Continue until help arrives.',
        redFlags: [
          'Loss of consciousness',
          'No pulse or breathing',
          'Severe uncontrolled bleeding',
          'Blue lips or fingernails',
        ],
        action: 'CALL 112 NOW — Do not delay',
      );
    }

    // URGENT — Needs medical attention soon
    if (_matchAny(text, [
      'difficulty breathing', 'shortness of breath', 'high fever',
      'severe headache', 'vomiting blood', 'fracture', 'broken bone',
      'dislocated', 'head injury', 'concussion', 'dizziness', 'fainting',
      'severe pain', 'abdominal pain', 'kidney pain', 'appendix',
      'diabetic', 'blood sugar', 'insulin', 'asthma attack',
      'deep cut', 'infection spreading', 'confusion', 'blurred vision',
    ])) {
      return TriageResult(
        severity: TriageSeverity.urgent,
        verdict: '🟠 URGENT — Seek Medical Care Within 1–2 Hours',
        advice:
            'Your symptoms need prompt medical evaluation. Go to the nearest '
            'emergency clinic or urgent care center. Do not drive yourself if '
            'you feel dizzy or in severe pain. Keep calm and monitor symptoms closely.',
        redFlags: [
          'Symptoms rapidly worsening',
          'Fever above 39.5°C (103°F)',
          'Loss of balance or coordination',
          'Confusion or memory loss',
        ],
        action: 'Go to urgent care or call your doctor immediately',
      );
    }

    // MILD — Can manage at home with monitoring
    if (_matchAny(text, [
      'cold', 'flu', 'fever', 'cough', 'sore throat', 'runny nose',
      'mild headache', 'nausea', 'upset stomach', 'diarrhea',
      'mild pain', 'muscle ache', 'back pain', 'sprain', 'minor cut',
      'bruise', 'rash', 'itching', 'heartburn', 'bloating',
      'mild dizziness', 'tiredness', 'fatigue',
    ])) {
      return TriageResult(
        severity: TriageSeverity.mild,
        verdict: '🟡 MILD — Monitor at Home',
        advice:
            'Your symptoms appear mild and manageable at home. Rest, stay hydrated, '
            'and take over-the-counter medication if appropriate. Monitor your symptoms. '
            'If they worsen or persist beyond 48 hours, see a doctor.',
        redFlags: [
          'Fever rising above 38.5°C',
          'Symptoms lasting more than 3 days',
          'New or unexpected symptoms appearing',
        ],
        action: 'Rest, hydrate, and monitor. See a doctor if worsening.',
      );
    }

    // MONITOR — General / unclear
    return TriageResult(
      severity: TriageSeverity.monitor,
      verdict: '🔵 MONITOR — Keep Observing',
      advice:
          'Based on your description, your condition does not appear immediately '
          'dangerous, but it\'s important to keep monitoring. If you notice any '
          'sudden change or worsening, seek medical help immediately.',
      redFlags: [
        'Any sudden or severe change',
        'High fever developing',
        'Chest tightness or pain',
      ],
      action: 'Monitor closely. Contact a healthcare provider if uncertain.',
    );
  }

  static bool _matchAny(String text, List<String> keywords) {
    return keywords.any((kw) => text.contains(kw));
  }
}

class TriageResult {
  final TriageSeverity severity;
  final String verdict;
  final String advice;
  final List<String> redFlags;
  final String action;

  const TriageResult({
    required this.severity,
    required this.verdict,
    required this.advice,
    required this.redFlags,
    required this.action,
  });

  Color get severityColor {
    switch (severity) {
      case TriageSeverity.critical:
        return const Color(0xFFDC2626);
      case TriageSeverity.urgent:
        return const Color(0xFFEA580C);
      case TriageSeverity.mild:
        return const Color(0xFFD97706);
      case TriageSeverity.monitor:
        return const Color(0xFF2563EB);
    }
  }

  String get severityEmoji {
    switch (severity) {
      case TriageSeverity.critical:
        return '🔴';
      case TriageSeverity.urgent:
        return '🟠';
      case TriageSeverity.mild:
        return '🟡';
      case TriageSeverity.monitor:
        return '🔵';
    }
  }
}

// Dart doesn't allow importing Flutter in model files used cross-platform,
// so Color is re-declared here as a simple passthrough wrapper.
class Color {
  final int value;
  const Color(this.value);
}
