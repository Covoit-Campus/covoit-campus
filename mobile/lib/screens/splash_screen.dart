import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_logo.dart';

/// Écran d'ouverture de l'application (maquette « ouverture-application »).
/// Affiché pendant la vérification de la session au démarrage.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppLogo(taille: 72, vertical: true),
              const SizedBox(height: 16),
              Text(
                'Partagez vos trajets vers le campus',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 32),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
