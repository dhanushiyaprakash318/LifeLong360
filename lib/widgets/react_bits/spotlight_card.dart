import 'package:flutter/material.dart';
import '../../theme/tailwind_theme.dart';

/// React Bits style Spotlight Card with glowing border and touch-spotlight gradient
class SpotlightCard extends StatefulWidget {
  final Widget child;
  final Color spotlightColor;
  final Color borderColor;
  final VoidCallback? onTap;
  final bool seniorMode;

  const SpotlightCard({
    super.key,
    required this.child,
    this.spotlightColor = Tailwind.cyan500,
    this.borderColor = const Color(0xFF334155),
    this.onTap,
    this.seniorMode = false,
  });

  @override
  State<SpotlightCard> createState() => _SpotlightCardState();
}

class _SpotlightCardState extends State<SpotlightCard> {
  Offset _touchPosition = Offset.zero;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final borderThickness = widget.seniorMode ? 2.5 : 1.0;
    final activeBorderColor = widget.seniorMode
        ? widget.spotlightColor
        : (_isHovered ? widget.spotlightColor : widget.borderColor);

    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (details) {
        setState(() {
          _touchPosition = details.localPosition;
          _isHovered = true;
        });
      },
      onTapUp: (_) => setState(() => _isHovered = false),
      onTapCancel: () => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: Tailwind.slate800.withOpacity(widget.seniorMode ? 0.95 : 0.7),
          borderRadius: BorderRadius.circular(widget.seniorMode ? 24 : 20),
          border: Border.all(
            color: activeBorderColor,
            width: borderThickness,
          ),
          boxShadow: [
            if (_isHovered || widget.seniorMode)
              BoxShadow(
                color: widget.spotlightColor.withOpacity(widget.seniorMode ? 0.25 : 0.15),
                blurRadius: widget.seniorMode ? 24 : 16,
                spreadRadius: widget.seniorMode ? 2 : 0,
                offset: const Offset(0, 8),
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.seniorMode ? 24 : 20),
          child: Stack(
            children: [
              // React Bits spotlight radial glow effect on tap
              if (_isHovered)
                Positioned(
                  left: _touchPosition.dx - 100,
                  top: _touchPosition.dy - 100,
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      radialGradient: RadialGradient(
                        colors: [
                          widget.spotlightColor.withOpacity(0.35),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.all(widget.seniorMode ? 20 : 16),
                child: widget.child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
