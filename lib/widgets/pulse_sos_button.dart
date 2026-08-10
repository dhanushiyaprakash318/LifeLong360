import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Rock-solid SOS Button: Single Tap or Hold triggers immediately.
class PulseSosButton extends StatefulWidget {
  final VoidCallback onTriggered;

  const PulseSosButton({
    super.key,
    required this.onTriggered,
  });

  @override
  State<PulseSosButton> createState() => _PulseSosButtonState();
}

class _PulseSosButtonState extends State<PulseSosButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idlePulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  bool _isPressed = false;

  void _handleTrigger() {
    HapticFeedback.heavyImpact();
    widget.onTriggered();
  }

  @override
  void dispose() {
    _idlePulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _handleTrigger,
      onLongPress: _handleTrigger,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapCancel: () => setState(() => _isPressed = false),
      onTapUp: (_) => setState(() => _isPressed = false),
      borderRadius: BorderRadius.circular(100),
      child: SizedBox(
        width: 190,
        height: 190,
        child: AnimatedBuilder(
          animation: _idlePulse,
          builder: (context, _) {
            final idle = 0.88 + (_idlePulse.value * 0.12);
            return Stack(
              alignment: Alignment.center,
              children: [
                // Outer breathing glow ring
                Transform.scale(
                  scale: _isPressed ? 1.08 : idle,
                  child: Container(
                    width: 190,
                    height: 190,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isPressed
                          ? AppColors.danger.withValues(alpha: 0.4)
                          : AppColors.dangerGlow,
                    ),
                  ),
                ),
                // Inner button surface
                AnimatedContainer(
                  duration: const Duration(milliseconds: 100),
                  width: _isPressed ? 152 : 144,
                  height: _isPressed ? 152 : 144,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.dangerGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.dangerGlow,
                        blurRadius: _isPressed ? 35 : 20,
                        spreadRadius: _isPressed ? 6 : 2,
                      ),
                    ],
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.sos_rounded, color: Colors.white, size: 48),
                      SizedBox(height: 2),
                      Text(
                        'PRESS FOR SOS',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          letterSpacing: 1.0,
                        ),
                      ),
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
