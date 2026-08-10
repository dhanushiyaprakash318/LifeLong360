import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/first_aid_voice_service.dart';

// TriageEngine and classes live here to keep import clean
enum TriageSeverity { critical, urgent, mild, monitor }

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

  String get severityLabel {
    switch (severity) {
      case TriageSeverity.critical:
        return 'CRITICAL';
      case TriageSeverity.urgent:
        return 'URGENT';
      case TriageSeverity.mild:
        return 'MILD';
      case TriageSeverity.monitor:
        return 'MONITOR';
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

class TriageEngine {
  static TriageResult evaluate(String input) {
    final text = input.toLowerCase();

    if (_matchAny(text, [
      'chest pain', 'heart attack', 'not breathing', 'unconscious',
      'unresponsive', 'no pulse', 'severe bleeding', 'stroke',
      'face drooping', 'arm weakness', 'slurred speech', 'seizure',
      'can\'t breathe', 'choking', 'anaphylaxis', 'severe allergic',
      'overdose', 'poisoning', 'arterial bleed', 'gushing blood',
    ])) {
      return const TriageResult(
        severity: TriageSeverity.critical,
        verdict: '🔴 CRITICAL — Call Emergency Services NOW',
        advice:
            'This is a life-threatening emergency. Call 112 immediately. '
            'Do not wait. If the person is unconscious and not breathing, '
            'start CPR now. Give 30 chest compressions followed by 2 rescue breaths. '
            'Continue until emergency services arrive.',
        redFlags: [
          'Loss of consciousness',
          'No pulse or breathing',
          'Severe uncontrolled bleeding',
          'Blue lips or fingernails',
          'Seizure activity',
        ],
        action: 'CALL 112 — Do Not Wait',
      );
    }

    if (_matchAny(text, [
      'difficulty breathing', 'shortness of breath', 'high fever',
      'severe headache', 'vomiting blood', 'fracture', 'broken bone',
      'dislocated', 'head injury', 'concussion', 'fainting',
      'severe pain', 'abdominal pain', 'appendix', 'kidney pain',
      'diabetic', 'blood sugar', 'asthma attack', 'deep cut',
      'confusion', 'blurred vision', 'severe burn', 'electric shock',
    ])) {
      return const TriageResult(
        severity: TriageSeverity.urgent,
        verdict: '🟠 URGENT — Seek Medical Care Within 1–2 Hours',
        advice:
            'Your symptoms require prompt medical attention. '
            'Go to the nearest emergency clinic or urgent care. '
            'Do not drive yourself if you feel dizzy or in severe pain. '
            'Ask someone to take you, or call an ambulance. '
            'Stay calm and monitor symptoms closely.',
        redFlags: [
          'Symptoms worsening rapidly',
          'Fever above 39.5°C (103°F)',
          'Loss of balance or coordination',
          'Confusion or memory loss',
        ],
        action: 'Go to urgent care or call your doctor now',
      );
    }

    if (_matchAny(text, [
      'cold', 'flu', 'fever', 'cough', 'sore throat', 'runny nose',
      'mild headache', 'nausea', 'upset stomach', 'diarrhea',
      'mild pain', 'muscle ache', 'back pain', 'sprain', 'minor cut',
      'bruise', 'rash', 'itching', 'heartburn', 'bloating',
      'mild dizziness', 'tiredness', 'fatigue', 'earache', 'toothache',
    ])) {
      return const TriageResult(
        severity: TriageSeverity.mild,
        verdict: '🟡 MILD — Can Be Managed at Home',
        advice:
            'Your symptoms appear mild and manageable at home. '
            'Rest as much as possible and stay well hydrated. '
            'Take over-the-counter medications if appropriate. '
            'Monitor your symptoms carefully. '
            'If they worsen or persist beyond 48 hours, see a doctor.',
        redFlags: [
          'Fever rising above 38.5°C',
          'Symptoms lasting more than 3 days',
          'Unexpected new symptoms developing',
        ],
        action: 'Rest, hydrate, monitor. See doctor if worsening.',
      );
    }

    return const TriageResult(
      severity: TriageSeverity.monitor,
      verdict: '🔵 MONITOR — Keep Observing',
      advice:
          'Based on your description, your condition does not appear immediately dangerous. '
          'However, it is important to keep observing closely. '
          'If you notice any sudden change, increased pain, or new symptoms, '
          'seek medical help immediately. Stay calm and note any changes.',
      redFlags: [
        'Any sudden or severe change',
        'High fever developing',
        'Chest tightness or pain emerging',
      ],
      action: 'Monitor closely. Contact healthcare provider if uncertain.',
    );
  }

  static bool _matchAny(String text, List<String> keywords) =>
      keywords.any((kw) => text.contains(kw));
}

class SymptomTriageScreen extends StatefulWidget {
  const SymptomTriageScreen({super.key});

  @override
  State<SymptomTriageScreen> createState() => _SymptomTriageScreenState();
}

class _SymptomTriageScreenState extends State<SymptomTriageScreen>
    with TickerProviderStateMixin {
  final _controller = TextEditingController();
  TriageResult? _result;
  bool _analyzing = false;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  late AnimationController _resultCtrl;
  late Animation<double> _resultAnim;

  final _voiceSvc = FirstAidVoiceService();

  final List<String> _quickSymptoms = [
    'Chest pain',
    'Shortness of breath',
    'High fever',
    'Severe headache',
    'Dizziness',
    'Nausea',
    'Back pain',
    'Cough',
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _resultCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _resultAnim = CurvedAnimation(parent: _resultCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulseCtrl.dispose();
    _resultCtrl.dispose();
    _voiceSvc.stop();
    super.dispose();
  }

  Future<void> _analyze() async {
    if (_controller.text.trim().isEmpty) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _analyzing = true;
      _result = null;
    });
    _resultCtrl.reset();

    // Simulate brief analysis delay
    await Future.delayed(const Duration(milliseconds: 900));

    final result = TriageEngine.evaluate(_controller.text);
    setState(() {
      _result = result;
      _analyzing = false;
    });
    _resultCtrl.forward();

    // Speak the verdict and advice
    await _voiceSvc.speak('${result.verdict}. ${result.advice}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeroCard(),
                  const SizedBox(height: 20),
                  _buildInputCard(),
                  const SizedBox(height: 16),
                  _buildQuickSymptoms(),
                  const SizedBox(height: 24),
                  if (_analyzing) _buildAnalyzingCard(),
                  if (_result != null && !_analyzing)
                    FadeTransition(
                      opacity: _resultAnim,
                      child: _buildResultCard(_result!),
                    ),
                  const SizedBox(height: 40),
                ],
              ),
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
        '🏥 Symptom Triage',
        style: TextStyle(
            color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildHeroCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0E7490), Color(0xFF0891B2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0E7490).withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          ScaleTransition(
            scale: _pulseAnim,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.health_and_safety_rounded,
                  color: Colors.white, size: 34),
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Smart Symptom Triage',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Describe your symptoms and get instant AI-powered severity assessment with spoken guidance.',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Describe Symptoms',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            maxLines: 4,
            decoration: InputDecoration(
              hintText:
                  'e.g. "I have chest pain and shortness of breath since 30 minutes"',
              hintStyle:
                  TextStyle(color: Colors.grey.shade500, fontSize: 13),
              filled: true,
              fillColor: const Color(0xFF0F172A),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    BorderSide(color: Colors.white.withOpacity(0.1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    BorderSide(color: Colors.white.withOpacity(0.08)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: Color(0xFF0891B2), width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _analyze,
              icon: const Icon(Icons.search_rounded, color: Colors.white),
              label: const Text(
                'Analyze Symptoms',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0891B2),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickSymptoms() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Select',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _quickSymptoms.map((s) {
            return GestureDetector(
              onTap: () {
                _controller.text =
                    _controller.text.isEmpty ? s : '${_controller.text}, $s';
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: Text(
                  s,
                  style: const TextStyle(
                    color: Color(0xFF7DD3FC),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAnalyzingCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              color: Color(0xFF0891B2),
              strokeWidth: 2.5,
            ),
          ),
          SizedBox(width: 14),
          Text(
            'Analyzing symptoms...',
            style: TextStyle(color: Colors.white70, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard(TriageResult result) {
    final color = result.severityColor;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: color.withOpacity(0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Severity badge
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withOpacity(0.4)),
                ),
                child: Text(
                  '${result.severityEmoji}  ${result.severityLabel}',
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                icon:
                    const Icon(Icons.volume_up_rounded, color: Colors.white70),
                onPressed: () =>
                    _voiceSvc.speak('${result.verdict}. ${result.advice}'),
                tooltip: 'Speak again',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            result.verdict,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              result.advice,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Immediate action
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withOpacity(0.25)),
            ),
            child: Row(
              children: [
                Icon(Icons.bolt_rounded, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    result.action,
                    style: TextStyle(
                      color: color,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Red flags
          const Text(
            '⚠️ Watch for These Warning Signs',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          ...result.redFlags.map((flag) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: Colors.orange.shade300, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      flag,
                      style: TextStyle(
                          color: Colors.orange.shade200, fontSize: 13),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
