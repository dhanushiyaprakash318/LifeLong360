import 'package:flutter/material.dart';

class FirstAidStep {
  final int stepNumber;
  final String title;
  final String description;
  final String spokenScript;
  final String? warning;

  const FirstAidStep({
    required this.stepNumber,
    required this.title,
    required this.description,
    required this.spokenScript,
    this.warning,
  });
}

class FirstAidTopic {
  final String id;
  final String title;
  final String category;
  final IconData icon;
  final Color themeColor;
  final String summary;
  final bool hasMetronome;
  final List<FirstAidStep> steps;

  const FirstAidTopic({
    required this.id,
    required this.title,
    required this.category,
    required this.icon,
    required this.themeColor,
    required this.summary,
    this.hasMetronome = false,
    required this.steps,
  });
}

class FirstAidDatabase {
  static const List<FirstAidTopic> topics = [
    FirstAidTopic(
      id: 'cpr_cardiac',
      title: 'CPR & Cardiac Arrest',
      category: 'Critical Emergency',
      icon: Icons.favorite,
      themeColor: Color(0xFFEF4444),
      summary: 'Chest compressions & rescue breathing for unresponsive victims.',
      hasMetronome: true,
      steps: [
        FirstAidStep(
          stepNumber: 1,
          title: 'Check Responsiveness & Breathing',
          description: 'Tap victim\'s shoulders firmly and shout "Are you OK?". Look at chest for 5-10 seconds for normal breathing.',
          spokenScript: 'Tap the shoulders firmly and shout: Are you OK? Check if the chest is rising and falling normally.',
          warning: 'If not breathing or only gasping, start CPR immediately!',
        ),
        FirstAidStep(
          stepNumber: 2,
          title: 'Call 911 / Emergency Services',
          description: 'Shout for help, tell a bystander to call 911 and get an AED (Defibrillator) immediately.',
          spokenScript: 'Shout for help! Tell someone to call 911 and bring an automated external defibrillator.',
        ),
        FirstAidStep(
          stepNumber: 3,
          title: 'Hand Position on Center of Chest',
          description: 'Place heel of one hand on lower half of breastbone. Interlock fingers of second hand on top. Keep arms straight.',
          spokenScript: 'Place the heel of your dominant hand on the center of the chest. Interlock your other hand above it with straight arms.',
        ),
        FirstAidStep(
          stepNumber: 4,
          title: 'Perform Chest Compressions (110 BPM)',
          description: 'Push hard and fast at 110 beats per minute. Push down 2 inches (5-6 cm). Allow full chest recoil after each push.',
          spokenScript: 'Push hard and fast in the center of the chest following the metronome beat. 30 compressions followed by 2 rescue breaths.',
          warning: 'Maintain 100 to 120 compressions per minute without stopping!',
        ),
        FirstAidStep(
          stepNumber: 5,
          title: 'Rescue Breaths & AED Use',
          description: 'After 30 compressions, tilt head back, pinch nose, give 2 rescue breaths. As soon as AED arrives, turn it on and follow voice prompts.',
          spokenScript: 'Tilt head, pinch nose, give 2 rescue breaths. Attach AED pads as soon as available and follow instructions.',
        ),
      ],
    ),

    FirstAidTopic(
      id: 'fall_trauma',
      title: 'Fall & Spinal Trauma',
      category: 'Trauma Care',
      icon: Icons.accessibility_new,
      themeColor: Color(0xFFF59E0B),
      summary: 'Safe management for severe drops, fractures, and spinal injuries.',
      hasMetronome: false,
      steps: [
        FirstAidStep(
          stepNumber: 1,
          title: 'Do Not Move the Person',
          description: 'Keep the victim still. Moving someone with a neck or spinal injury can cause permanent paralysis.',
          spokenScript: 'Do not move the victim! Keep their head, neck, and back completely still.',
          warning: 'CRITICAL: Avoid moving head or neck unless in immediate danger from fire or collapse.',
        ),
        FirstAidStep(
          stepNumber: 2,
          title: 'Assess Consciousness & Airway',
          description: 'Check if victim is alert. Talk softly to keep them calm. Check breathing without tilting the neck.',
          spokenScript: 'Speak clearly to keep them calm. Check breathing without moving their head or neck.',
        ),
        FirstAidStep(
          stepNumber: 3,
          title: 'Control Visible Bleeding',
          description: 'Apply firm, steady pressure around wounds with clean cloth. Avoid pushing directly on broken bones.',
          spokenScript: 'Apply firm pressure around bleeding areas using a clean cloth. Do not push on broken bones.',
        ),
        FirstAidStep(
          stepNumber: 4,
          title: 'Keep Warm & Wait for Paramedics',
          description: 'Cover victim with a jacket or blanket to prevent shock. Monitor breathing until help arrives.',
          spokenScript: 'Cover the victim with a blanket to keep them warm and monitor their breathing until medical help arrives.',
        ),
      ],
    ),

    FirstAidTopic(
      id: 'bleeding_control',
      title: 'Severe Bleeding',
      category: 'Hemorrhage',
      icon: Icons.bloodtype,
      themeColor: Color(0xFFDC2626),
      summary: 'Direct pressure, elevation, and tourniquet protocols.',
      hasMetronome: false,
      steps: [
        FirstAidStep(
          stepNumber: 1,
          title: 'Direct Pressure',
          description: 'Press firmly over the wound using a clean cloth, towel, or sterile gauze.',
          spokenScript: 'Apply immediate firm pressure directly over the wound with a clean cloth.',
        ),
        FirstAidStep(
          stepNumber: 2,
          title: 'Elevate Limb Above Heart',
          description: 'If there are no broken bones, raise the bleeding arm or leg above the level of the heart.',
          spokenScript: 'Raise the injured arm or leg above the heart while maintaining firm pressure.',
        ),
        FirstAidStep(
          stepNumber: 3,
          title: 'Apply Pressure Bandage',
          description: 'Wrap a bandage tightly over the cloth. Do not remove original cloth if blood soaks through — add more layers.',
          spokenScript: 'Wrap a tight pressure bandage. If blood soaks through, add more layers without removing original pads.',
        ),
        FirstAidStep(
          stepNumber: 4,
          title: 'Tourniquet Protocol (Severe Arterial)',
          description: 'For severe spurting arterial limb bleeding, place tourniquet 2-3 inches above wound. Tighten until bleeding stops.',
          spokenScript: 'If severe spurting bleeding continues on a limb, apply a tourniquet 2 to 3 inches above the wound and note the time.',
          warning: 'Note exact time tourniquet was applied for emergency responders!',
        ),
      ],
    ),

    FirstAidTopic(
      id: 'choking',
      title: 'Choking (Heimlich)',
      category: 'Airway Emergency',
      icon: Icons.air,
      themeColor: Color(0xFF8B5CF6),
      summary: 'Abdominal thrusts for conscious adults & children.',
      hasMetronome: false,
      steps: [
        FirstAidStep(
          stepNumber: 1,
          title: 'Ask "Are you choking?"',
          description: 'If victim cannot speak, cough, or breathe, choking is confirmed. Act immediately.',
          spokenScript: 'Ask if they are choking. If they cannot speak or cough, stand behind them immediately.',
        ),
        FirstAidStep(
          stepNumber: 2,
          title: 'Stand Behind & Wrap Arms',
          description: 'Stand behind victim, place one foot slightly forward for balance. Wrap arms around waist.',
          spokenScript: 'Stand behind them, wrap your arms around their waist, and lean them slightly forward.',
        ),
        FirstAidStep(
          stepNumber: 3,
          title: 'Abdominal Thrusts',
          description: 'Make a fist with one hand just above navel. Grasp fist with other hand. Pull inward & upward sharply.',
          spokenScript: 'Place a fist just above their belly button. Pull inward and upward sharply until object is dislodged.',
          warning: 'Repeat upward thrusts until object is expelled or person becomes unconscious.',
        ),
      ],
    ),
  ];
}
