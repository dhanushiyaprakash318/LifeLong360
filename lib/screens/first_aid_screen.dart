import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';

class _FirstAidTopic {
  final String title;
  final IconData icon;
  final List<String> steps;
  const _FirstAidTopic(this.title, this.icon, this.steps);
}

const _topics = [
  _FirstAidTopic('Suspected accident / trauma', Icons.car_crash_outlined, [
    'Keep the person still — do not move them unless there is immediate danger.',
    'Check for responsiveness and breathing.',
    'Call for emergency medical help immediately.',
    'Keep them warm and calm until help arrives.',
  ]),
  _FirstAidTopic('Heavy bleeding', Icons.bloodtype_outlined, [
    'Apply firm, direct pressure to the wound with a clean cloth.',
    'Keep pressure steady — do not repeatedly lift to check.',
    'Raise the injured area above heart level if possible.',
    'Seek emergency help if bleeding does not slow.',
  ]),
  _FirstAidTopic('Unconscious but breathing', Icons.airline_seat_flat_outlined, [
    'Place the person in the recovery position, on their side.',
    'Tilt the head back slightly to keep the airway open.',
    'Monitor breathing continuously until help arrives.',
    'Do not give food, water, or medication.',
  ]),
  _FirstAidTopic('CPR', Icons.favorite_border, [
    'Only begin CPR if trained and the person is not breathing normally.',
    'Call emergency services first, or have someone else call.',
    'Push hard and fast in the center of the chest, about 100–120 per minute.',
    'Continue until help arrives or the person responds.',
  ]),
];

class FirstAidScreen extends StatelessWidget {
  const FirstAidScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      appBar: AppBar(title: const Text('First aid guidance')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
        children: [
          GlassCard(
            tint: AppColors.bgCardAlt,
            child: const Row(children: [
              Icon(Icons.info_outline, color: AppColors.amberInfo),
              SizedBox(width: 12),
              Expanded(
                child: Text('Informational only — does not replace professional medical care.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 20),
          ..._topics.map((topic) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: GlassCard(
              child: Theme(
                data: Theme.of(context).copyWith(
                  dividerColor: Colors.transparent,
                  unselectedWidgetColor: AppColors.textSecondary,
                ),
                child: ExpansionTile(
                  leading: Icon(topic.icon, color: AppColors.safe, size: 28),
                  title: Text(topic.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10, left: 16, right: 16, bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: topic.steps.asMap().entries.map((entry) {
                          final idx = entry.key + 1;
                          final step = entry.value;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('$idx. ', style: const TextStyle(color: AppColors.safe, fontWeight: FontWeight.bold)),
                                Expanded(
                                  child: Text(
                                    step,
                                    style: const TextStyle(color: AppColors.textPrimary, height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )),
        ],
      ),
    );
  }
}
