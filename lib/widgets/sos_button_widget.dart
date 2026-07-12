import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/sos_provider.dart';

class SosButtonWidget extends StatelessWidget {
  const SosButtonWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SosProvider>(
      builder: (context, sosProvider, child) {
        return GestureDetector(
          onTap: () {
            if (sosProvider.isSosActive) {
              sosProvider.cancelSos();
            } else {
              sosProvider.triggerSos();
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: sosProvider.isSosActive ? Colors.red.shade900 : AppTheme.alertColor,
              boxShadow: [
                BoxShadow(
                  color: (sosProvider.isSosActive ? Colors.red.shade900 : AppTheme.alertColor).withOpacity(0.5),
                  blurRadius: 20,
                  spreadRadius: 10,
                ),
              ],
            ),
            child: Center(
              child: Text(
                sosProvider.isSosActive ? 'CANCEL SOS' : 'SOS',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
