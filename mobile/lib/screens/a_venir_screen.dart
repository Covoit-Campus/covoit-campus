import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Écran provisoire : sera remplacé par la TS indiquée.
class AVenirScreen extends StatelessWidget {
  const AVenirScreen({super.key, required this.titre, required this.tache});

  final String titre;
  final String tache;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titre)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Cet écran arrive bientôt ($tache).',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
      ),
    );
  }
}
