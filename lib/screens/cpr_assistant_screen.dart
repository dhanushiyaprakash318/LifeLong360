import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/first_aid_content.dart';
import '../services/first_aid_voice_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';

class CprAssistantScreen extends StatefulWidget {
  final String initialTopicId;
  const CprAssistantScreen({super.key, this.initialTopicId = 'cpr_cardiac'});

  @override
  State<CprAssistantScreen> createState() => _CprAssistantScreenState();
}

class _CprAssistantScreenState extends State<CprAssistantScreen>
    with SingleTickerProviderStateMixin {
  late FirstAidTopic _activeTopic;
  int _currentStepIndex = 0;
  bool _isPlayingVoice = false;
  int _metronomeBeat = 0;
  final FirstAidVoiceService _voiceService = FirstAidVoiceService();

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _activeTopic = FirstAidDatabase.topics.firstWhere(
      (t) => t.id == widget.initialTopicId,
      orElse: () => FirstAidDatabase.topics.first,
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOutBack),
    );

    // Speak initial step script
    _speakCurrentStep();
  }

  @override
  void dispose() {
    _voiceService.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _speakCurrentStep() {
    final step = _activeTopic.steps[_currentStepIndex];
    setState(() => _isPlayingVoice = true);
    _voiceService.speakScript(step.spokenScript).then((_) {
      if (mounted) setState(() => _isPlayingVoice = false);
    });
  }

  void _toggleMetronome() {
    if (_voiceService.isMetronomeRunning) {
      _voiceService.stopCprMetronome();
      setState(() => _metronomeBeat = 0);
    } else {
      _voiceService.startCprMetronome(onBeat: (beat) {
        if (!mounted) return;
        setState(() => _metronomeBeat = beat);
        _pulseController.forward(from: 0.0).then((_) => _pulseController.reverse());
      });
    }
  }

  void _selectTopic(FirstAidTopic topic) {
    _voiceService.stopCprMetronome();
    setState(() {
      _activeTopic = topic;
      _currentStepIndex = 0;
      _metronomeBeat = 0;
    });
    _speakCurrentStep();
  }

  void _nextStep() {
    if (_currentStepIndex < _activeTopic.steps.length - 1) {
      setState(() => _currentStepIndex++);
      _speakCurrentStep();
    }
  }

  void _prevStep() {
    if (_currentStepIndex > 0) {
      setState(() => _currentStepIndex--);
      _speakCurrentStep();
    }
  }

  Future<void> _makeCall(String number) async {
    final uri = Uri.parse('tel:$number');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentStep = _activeTopic.steps[_currentStepIndex];
    final isCpr = _activeTopic.hasMetronome;

    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      appBar: AppBar(
        title: const Text('Emergency Spoken First-Aid'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.phone_in_talk, color: AppColors.danger),
            onPressed: () => _makeCall('911'),
            tooltip: 'Call 911',
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.bgGradient),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            // ── Topic Selector Chips ────────────────────────────────
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: FirstAidDatabase.topics.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, idx) {
                  final t = FirstAidDatabase.topics[idx];
                  final isSelected = t.id == _activeTopic.id;
                  return ChoiceChip(
                    avatar: Icon(t.icon, size: 16, color: isSelected ? Colors.white : t.themeColor),
                    label: Text(t.title),
                    selected: isSelected,
                    selectedColor: t.themeColor,
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                    onSelected: (_) => _selectTopic(t),
                  );
                },
              ),
            ),

            const SizedBox(height: 14),

            // ── Main Step Card ──────────────────────────────────────
            Expanded(
              child: ListView(
                children: [
                  GlassCard(
                    padding: const EdgeInsets.all(18),
                    tint: _activeTopic.themeColor.withValues(alpha: 0.1),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header info
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _activeTopic.themeColor.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(_activeTopic.icon, color: _activeTopic.themeColor, size: 24),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _activeTopic.title,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  Text(
                                    'Step ${_currentStepIndex + 1} of ${_activeTopic.steps.length}',
                                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(_isPlayingVoice ? Icons.volume_up : Icons.play_circle_fill,
                                  color: AppColors.safe, size: 28),
                              onPressed: _speakCurrentStep,
                              tooltip: 'Replay Spoken Audio',
                            ),
                          ],
                        ),

                        const Divider(height: 24, color: Colors.white24),

                        // Step Title
                        Text(
                          currentStep.title,
                          style: TextStyle(
                            color: _activeTopic.themeColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Description
                        Text(
                          currentStep.description,
                          style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4),
                        ),

                        const SizedBox(height: 14),

                        // Spoken Script Box
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.record_voice_over, color: AppColors.amberInfo, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '"${currentStep.spokenScript}"',
                                  style: const TextStyle(
                                    color: AppColors.amberInfo,
                                    fontStyle: FontStyle.italic,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Warning callout (if present)
                        if (currentStep.warning != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.danger.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.danger.withValues(alpha: 0.5)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.warning, color: AppColors.danger, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    currentStep.warning!,
                                    style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold, fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ── CPR Metronome Card (Only for CPR topic) ─────────
                  if (isCpr) ...[
                    GlassCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'CPR Metronome (110 BPM)',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  Text(
                                    'American Heart Association standard pace',
                                    style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                                  ),
                                ],
                              ),
                              ElevatedButton.icon(
                                onPressed: _toggleMetronome,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _voiceService.isMetronomeRunning ? AppColors.danger : AppColors.safe,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                icon: Icon(_voiceService.isMetronomeRunning ? Icons.pause : Icons.play_arrow),
                                label: Text(_voiceService.isMetronomeRunning ? 'Pause Beat' : 'Start 110 BPM'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ScaleTransition(
                            scale: _pulseAnimation,
                            child: Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _voiceService.isMetronomeRunning
                                    ? AppColors.danger.withValues(alpha: 0.25)
                                    : Colors.white10,
                                border: Border.all(
                                  color: _voiceService.isMetronomeRunning ? AppColors.danger : Colors.white24,
                                  width: 4,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _metronomeBeat > 0 ? '$_metronomeBeat' : 'PUSH',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 28,
                                    ),
                                  ),
                                  const Text(
                                    'OF 30',
                                    style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _metronomeBeat == 30
                                ? '⚠️ GIVE 2 RESCUE BREATHS NOW!'
                                : 'Push down 5-6 cm in center of chest',
                            style: TextStyle(
                              color: _metronomeBeat == 30 ? AppColors.amberInfo : AppColors.textSecondary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
            ),

            // ── Navigation Buttons ──────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _currentStepIndex > 0 ? _prevStep : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white38),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Previous Step'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _currentStepIndex < _activeTopic.steps.length - 1 ? _nextStep : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _activeTopic.themeColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Next Step'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
