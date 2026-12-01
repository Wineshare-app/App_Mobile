import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';

/// Page plein écran affichée quand `app_config/metadata.maintenance == true`.
/// Bascule pilotée en temps réel par [MaintenanceGate].
class MaintenancePage extends StatelessWidget {
  const MaintenancePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WsColor.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.build_rounded,
                size: 72,
                color: WsColor.primary,
              ),
              sh(24),
              Text(
                "Application en maintenance",
                textAlign: TextAlign.center,
                style: WsText.display(22),
              ),
              sh(12),
              Text(
                "Merci de réessayer plus tard.",
                textAlign: TextAlign.center,
                style: WsText.bodySecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
