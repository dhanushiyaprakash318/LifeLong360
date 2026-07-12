import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/sos_provider.dart';
import '../dashboard/sos_countdown_screen.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final List<Map<String, dynamic>> _messages = [
    {
      "sender": "bot",
      "text": "Hello! I am your AI First-Aid assistant. Describe the situation or tap a quick category below, and I will guide you through immediate lifesaving steps.",
      "type": "text",
    }
  ];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _firstAidGuides = [
    {
      "id": "burns",
      "chip": "🔥 Burns",
      "title": "Thermal & Chemical Burns",
      "keywords": ["burn", "fire", "hot", "scald", "acid", "chemical", "steam"],
      "isCritical": false,
      "steps": [
        "Cool the burn immediately under cool (not cold) running water for 10-20 minutes.",
        "Remove any tight clothing, rings, or jewelry near the burn before swelling starts.",
        "Cover the burn loosely with a clean, sterile, non-adherent bandage or clean plastic wrap.",
        "Take over-the-counter pain relief (e.g. ibuprofen) if needed."
      ],
      "warnings": [
        "Do NOT apply ice, butter, grease, or ointments to the burn.",
        "Do NOT pop any blisters, as this increases infection risk."
      ]
    },
    {
      "id": "bleeding",
      "chip": "🩸 Bleeding",
      "title": "Severe Wounds & Bleeding",
      "keywords": ["bleed", "cut", "blood", "wound", "slash", "hemorrhage", "gash"],
      "isCritical": true,
      "steps": [
        "Apply firm, direct pressure on the wound using a clean cloth or sterile dressing.",
        "Keep pressure constant until the bleeding stops. If blood seeps through, add more layers without removing the first one.",
        "Elevate the injured limb above heart level if possible to reduce blood flow.",
        "Help the person lie down and keep them warm to prevent shock."
      ],
      "warnings": [
        "Do NOT remove embedded objects (like glass or wood); press firmly around the object instead.",
        "Do NOT apply a tourniquet unless trained and direct pressure fails."
      ]
    },
    {
      "id": "choking",
      "chip": "💨 Choking",
      "title": "Choking (Conscious Person)",
      "keywords": ["choke", "cough", "breathless", "airway", "blocked throat", "swallowed"],
      "isCritical": true,
      "steps": [
        "Stand behind the person, wrap your arms around their waist, and lean them forward.",
        "Perform 5 back blows between the shoulder blades with the heel of your hand.",
        "If block persists, perform 5 abdominal thrusts (Heimlich maneuver): place your fist just above the navel and press inward and upward.",
        "Alternate 5 back blows and 5 abdominal thrusts until the object is expelled."
      ],
      "warnings": [
        "Do NOT perform abdominal thrusts on infants (under 1 year) or pregnant women; use chest thrusts instead.",
        "Do NOT do a blind finger sweep, as it can push the object deeper."
      ]
    },
    {
      "id": "heart",
      "chip": "🫀 Heart Attack",
      "title": "Chest Pain & Heart Attack",
      "keywords": ["heart", "chest pain", "tightness", "cardiac", "heart attack", "clog", "left arm"],
      "isCritical": true,
      "steps": [
        "Have the person sit down, rest, and try to stay calm.",
        "Loosen any tight clothing around their neck and chest.",
        "Ask if they take nitroglycerin for a known heart condition and help them take it.",
        "If conscious and not allergic, have them chew one adult aspirin (325mg)."
      ],
      "warnings": [
        "Do NOT leave the person alone.",
        "Do NOT allow them to walk or exert themselves.",
        "Do NOT wait to see if symptoms go away before calling for help."
      ]
    },
    {
      "id": "stroke",
      "chip": "🧠 Stroke",
      "title": "Stroke (FAST Protocol)",
      "keywords": ["stroke", "paralysis", "slur", "numb", "facial", "droop", "FAST"],
      "isCritical": true,
      "steps": [
        "Face: Ask the person to smile. Does one side of the face droop?",
        "Arms: Ask them to raise both arms. Does one drift downward?",
        "Speech: Ask them to repeat a simple phrase. Is their speech slurred or strange?",
        "Time: If you observe any of these signs, note the time symptoms started and trigger SOS immediately."
      ],
      "warnings": [
        "Do NOT give the person food, drink, or aspirin (as it can worsen hemorrhagic strokes)."
      ]
    },
    {
      "id": "fracture",
      "chip": "🦴 Fracture",
      "title": "Fractures & Broken Bones",
      "keywords": ["fracture", "break", "bone", "snap", "sprain", "dislocate", "leg", "arm"],
      "isCritical": false,
      "steps": [
        "Control any bleeding first by applying direct pressure around the wound.",
        "Immobilize the injured area. Do NOT try to realign the bone; support it with a splint or sling.",
        "Apply a cold pack wrapped in a cloth to reduce swelling and ease pain.",
        "Keep the person calm and elevate the injury if possible."
      ],
      "warnings": [
        "Do NOT try to push a protruding bone back in.",
        "Do NOT move the person if you suspect a neck, back, or spine injury."
      ]
    },
    {
      "id": "bites",
      "chip": "🐍 Bites",
      "title": "Snake & Animal Bites",
      "keywords": ["bite", "sting", "dog", "cat", "snake", "insect", "bee", "wasp", "venom"],
      "isCritical": true,
      "steps": [
        "Wash the wound gently with soap and clean water immediately (for animal bites).",
        "If it is a snake bite, keep the bitten limb completely still and positioned below heart level to slow venom spread.",
        "Apply a clean, dry bandage loosely over the area.",
        "Note the appearance of the animal or snake to describe to medical professionals."
      ],
      "warnings": [
        "Do NOT try to suck out venom.",
        "Do NOT cut the wound or apply a tourniquet.",
        "Do NOT apply ice or submerge the bite in water."
      ]
    },
    {
      "id": "poison",
      "chip": "🧪 Poisoning",
      "title": "Poisoning & Chemical Exposure",
      "keywords": ["poison", "toxic", "swallow chemical", "inhale gas", "pill", "overdose", "acid swallow"],
      "isCritical": true,
      "steps": [
        "Identify the substance if possible (container, smell, label).",
        "If skin/eyes are exposed, flush immediately with warm running water for 15-20 minutes.",
        "If inhaled, move the person to fresh air immediately.",
        "If swallowed, call poison control or emergency services; do NOT induce vomiting unless instructed."
      ],
      "warnings": [
        "Do NOT give the person anything to eat or drink unless advised by professionals.",
        "Do NOT induce vomiting, especially for acids or petroleum products."
      ]
    }
  ];

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _triggerSosCountdown() {
    final sos = Provider.of<SosProvider>(context, listen: false);
    sos.startCountdown(triggerType: 'sos_button');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SosCountdownScreen()),
    );
  }

  void _sendMessage() {
    final query = _controller.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _messages.add({"sender": "user", "text": query, "type": "text"});
    });
    _controller.clear();
    _scrollToBottom();

    // Match keywords
    Map<String, dynamic>? bestMatch;
    int maxScore = 0;

    final lowerQuery = query.toLowerCase();

    for (final guide in _firstAidGuides) {
      int score = 0;
      for (final keyword in guide["keywords"] as List<String>) {
        if (lowerQuery.contains(keyword)) {
          score += 5;
        }
      }
      if (score > maxScore) {
        maxScore = score;
        bestMatch = guide;
      }
    }

    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() {
        if (bestMatch != null && maxScore > 0) {
          _messages.add({
            "sender": "bot",
            "type": "guide",
            "title": bestMatch!["title"],
            "steps": bestMatch!["steps"],
            "warnings": bestMatch!["warnings"],
            "isCritical": bestMatch!["isCritical"],
          });
        } else {
          _messages.add({
            "sender": "bot",
            "type": "text",
            "text": "I couldn't match that description precisely. If it is a life-threatening emergency, please trigger SOS immediately.\n\nOtherwise, tap one of the categories below for step-by-step assistance.",
          });
        }
      });
      _scrollToBottom();
    });
  }

  void _handleGuideClick(Map<String, dynamic> guide) {
    setState(() {
      _messages.add({
        "sender": "bot",
        "type": "guide",
        "title": guide["title"],
        "steps": guide["steps"],
        "warnings": guide["warnings"],
        "isCritical": guide["isCritical"],
      });
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('AI First-Aid'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Chat Message List
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16.0),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  final isUser = msg["sender"] == "user";

                  if (isUser) {
                    return Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12.0, left: 40.0),
                        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
                        decoration: const BoxDecoration(
                          color: AppTheme.primaryColor,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(20),
                            topRight: Radius.circular(20),
                            bottomLeft: Radius.circular(20),
                          ),
                        ),
                        child: Text(
                          msg["text"] ?? "",
                          style: const TextStyle(fontSize: 15, color: Colors.white),
                        ),
                      ),
                    );
                  }

                  // Bot Render
                  if (msg["type"] == "text") {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12.0, right: 40.0),
                        padding: const EdgeInsets.symmetric(vertical: 14.0, horizontal: 18.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(20),
                            topRight: Radius.circular(20),
                            bottomRight: Radius.circular(20),
                          ),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 4))
                          ],
                        ),
                        child: Text(
                          msg["text"] ?? "",
                          style: const TextStyle(fontSize: 15, color: AppTheme.textColor, height: 1.4),
                        ),
                      ),
                    );
                  }

                  // Bot Guide Render (Rich Layout)
                  final steps = msg["steps"] as List<dynamic>? ?? [];
                  final warnings = msg["warnings"] as List<dynamic>? ?? [];
                  final isCritical = msg["isCritical"] as bool? ?? false;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 16.0, right: 20.0),
                    padding: const EdgeInsets.all(18.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                        bottomRight: Radius.circular(24),
                      ),
                      border: Border.all(color: isCritical ? AppTheme.alertColor.withOpacity(0.3) : Colors.grey.shade200, width: 1.5),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 5))
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Guide Title
                        Row(
                          children: [
                            const Icon(Icons.medical_services_rounded, color: AppTheme.primaryColor, size: 22),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                msg["title"] ?? "First Aid Guide",
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.textColor),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24),

                        // Action Steps
                        const Text(
                          '🛑 IMMEDIATE ACTIONS:',
                          style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textColor, fontSize: 13, letterSpacing: 0.5),
                        ),
                        const SizedBox(height: 8),
                        ...steps.asMap().entries.map((entry) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${entry.key + 1}. ', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor, fontSize: 14)),
                                Expanded(
                                  child: Text(
                                    entry.value,
                                    style: const TextStyle(fontSize: 14, color: AppTheme.textColor, height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),

                        // Warnings Card
                        if (warnings.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFFCA5A5), width: 1),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.warning_amber_rounded, color: AppTheme.alertColor, size: 18),
                                    SizedBox(width: 6),
                                    Text(
                                      'CRITICAL WARNINGS:',
                                      style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.alertColor, fontSize: 12),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ...warnings.map((w) => Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 2.0),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('• ', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.alertColor)),
                                          Expanded(
                                            child: Text(
                                              w,
                                              style: const TextStyle(fontSize: 12, color: Color(0xFF7F1D1D), height: 1.3),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )),
                              ],
                            ),
                          ),
                        ],

                        // Emergency Button
                        if (isCritical) ...[
                          const SizedBox(height: 18),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.alertColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 0,
                            ),
                            icon: const Icon(Icons.sos_rounded, size: 20),
                            label: const Text('🚨 TRIGGER EMERGENCY SOS NOW', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                            onPressed: _triggerSosCountdown,
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),

            // Suggestion Chips (Horizontal Scroll)
            Container(
              height: 48,
              color: Colors.transparent,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _firstAidGuides.length,
                itemBuilder: (context, index) {
                  final guide = _firstAidGuides[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ActionChip(
                      elevation: 0,
                      pressElevation: 2,
                      backgroundColor: Colors.white,
                      surfaceTintColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      label: Text(
                        guide["chip"],
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textColor,
                        ),
                      ),
                      onPressed: () => _handleGuideClick(guide),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // Text input row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))
                        ],
                      ),
                      child: TextField(
                        controller: _controller,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: const InputDecoration(
                          hintText: "Describe symptoms (e.g. burn, bleed)...",
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _sendMessage,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: AppTheme.primaryColor,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.send_rounded, color: Colors.white, size: 22),
                    ),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
