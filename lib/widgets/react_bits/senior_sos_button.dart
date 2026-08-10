import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/tailwind_theme.dart';

/// React Bits style pulsating SOS button adapted for senior citizens
class SeniorSosButton extends StatefulWidget {
  final VoidCallback onTriggered;
  final bool seniorMode;

  const SeniorSosButton({
    super.key,
    required this.onTriggered,
    this.seniorMode = false,
  });

  @override
  State<SeniorSosButton> createState() => _SeniorSosButtonState();
}

class _SeniorSosButtonState extends State<SeniorSosButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnim = Tween<double>(begin: 1.0, end: 1.08)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final buttonSize = widget.seniorMode ? 190.0 : 160.0;
    final iconSize = widget.seniorMode ? 64.0 : 52.0;

    return ScaleTransition(
      scale: _pulseAnim,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          HapticFeedback.heavyImpact();
          widget.onTriggered();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        child: Container(
          width: buttonSize,
          height: buttonSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: Tailwind.gradientSos,
            border: Border.all(
              color: Colors.white,
              width: widget.seniorMode ? 4.0 : 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Tailwind.rose600.withOpacity(_isPressed ? 0.8 : 0.45),
                blurRadius: widget.seniorMode ? 36 : 24,
                spreadRadius: widget.seniorMode ? 6 : 2,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.sos_rounded,
                color: Colors.white,
                size: iconSize,
              ),
              const SizedBox(height: 4),
              Text(
                'PRESS FOR HELP',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: widget.seniorMode ? 14 : 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              if (widget.seniorMode) ...[
                const SizedBox(height: 2),
                const Text(
                  'TAP ONCE TO ALERT',
                  style: TextStyle(
                    color: Color(0xFFFECDD3),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
