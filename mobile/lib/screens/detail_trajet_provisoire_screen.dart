import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/mon_trajet.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';

/// Détail d'un trajet, provisoire jusqu'à la TS34. Garde seulement le bouton
/// « Voir les passagers » (TS38), que la TS34 reprendra dans le vrai détail.
class DetailTrajetProvisoireScreen extends StatelessWidget {
  const DetailTrajetProvisoireScreen({
    super.key,
    required this.idTrajet,
    this.trajet,
  });

  final int idTrajet;

  /// Trajet venu de « Mes trajets », pour l'en-tête de l'écran Passagers.
  /// Null si l'écran est ouvert directement par son adresse.
  final MonTrajet? trajet;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Détail du trajet')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Le détail du trajet arrive bientôt (TS34).',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => context.push(
                  AppRoutes.passagersDe(idTrajet),
                  extra: trajet,
                ),
                icon: const Icon(Icons.group_outlined),
                label: const Text('Voir les passagers'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
