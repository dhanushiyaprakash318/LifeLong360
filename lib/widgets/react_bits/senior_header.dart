import 'package:flutter/material.dart';
import '../../theme/tailwind_theme.dart';

class SeniorHeader extends StatelessWidget {
  final String userName;
  final bool seniorMode;
  final ValueChanged<bool> onSeniorModeChanged;

  const SeniorHeader({
    super.key,
    required this.userName,
    required this.seniorMode,
    required this.onSeniorModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(seniorMode ? 20 : 16),
      decoration: BoxDecoration(
        color: seniorMode ? Tailwind.slate800 : Tailwind.slate900.withOpacity(0.8),
        borderRadius: BorderRadius.circular(seniorMode ? 24 : 20),
        border: Border.all(
          color: seniorMode ? Tailwind.emerald400 : Tailwind.slate700,
          width: seniorMode ? 2.5 : 1.0,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back,',
                      style: Tailwind.body(seniorMode: seniorMode),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      userName.isNotEmpty ? userName : 'User',
                      style: Tailwind.heading1(seniorMode: seniorMode),
                    ),
                  ],
                ),
              ),
              // Senior Mode Switch
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: seniorMode
                      ? Tailwind.emerald500.withOpacity(0.2)
                      : Tailwind.slate800,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: seniorMode ? Tailwind.emerald400 : Tailwind.slate600,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      seniorMode ? '👵 Elder Mode ON' : '👵 Elder Mode',
                      style: TextStyle(
                        color: seniorMode ? Tailwind.emerald400 : Colors.white70,
                        fontSize: seniorMode ? 13 : 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Switch(
                      value: seniorMode,
                      onChanged: onSeniorModeChanged,
                      activeColor: Tailwind.emerald400,
                      activeTrackColor: Tailwind.emerald600.withOpacity(0.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
