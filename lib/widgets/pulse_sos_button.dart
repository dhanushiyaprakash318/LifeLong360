import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Hold-to-trigger (not tap) so a pocket touch can't fire an emergency.
/// Idle "breathing" pulse + a fill-ring while holding.
class PulseSosButton extends StatefulWidget {
  final VoidCallback onTriggered;
  final Duration holdDuration;

  const PulseSosButton({
    super.key,
    required this.onTriggered,
    this.holdDuration = const Duration(milliseconds: 900),
  });

  @override
  State<PulseSosButton> createState() => _PulseSosButtonState();
}

class _PulseSosButtonState extends State<PulseSosButton> with TickerProviderStateMixin {
  late final AnimationController _idlePulse =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
  late final AnimationController _holdController =
      AnimationController(vsync: this, duration: widget.holdDuration);

  @override
  void initState() {
    super.initState();
    _holdController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onTriggered();
        _holdController.reset();
      }
    });
  }

  @override
  void dispose() {
    _idlePulse.dispose();
    _holdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: (_) => _holdController.forward(),
      onLongPressEnd: (_) => _holdController.reverse(),
      onLongPressCancel: () => _holdController.reverse(),
      child: SizedBox(
        width: 220,
        height: 220,
        child: AnimatedBuilder(
          animation: Listenable.merge([_idlePulse, _holdController]),
          builder: (context, _) {
            final idle = 0.85 + (_idlePulse.value * 0.15);
            return Stack(
              alignment: Alignment.center,
              children: [
                Transform.scale(
                  scale: idle,
                  child: Container(
                    width: 220, height: 220,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.dangerGlow),
                  ),
                ),
                Transform.scale(
                  scale: 0.9 + (_idlePulse.value * 0.08),
                  child: Container(
                    width: 180, height: 180,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.danger.withOpacity(0.18)),
                  ),
                ),
                SizedBox(
                  width: 160, height: 160,
                  child: CircularProgressIndicator(
                    value: _holdController.value == 0 ? null : _holdController.value,
                    strokeWidth: 5,
                    backgroundColor: Colors.transparent,
                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                  ),
                ),
                Container(
                  width: 148, height: 148,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.dangerGradient,
                    boxShadow: [BoxShadow(color: AppColors.dangerGlow, blurRadius: 30, spreadRadius: 4)],
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.sos_rounded, color: Colors.white, size: 40),
                      SizedBox(height: 4),
                      Text('HOLD FOR SOS',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1.1)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
