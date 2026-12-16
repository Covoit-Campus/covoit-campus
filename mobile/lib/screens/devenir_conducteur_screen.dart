import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Écran « Devenir conducteur » (maquette 108, TS17), ouvert depuis le
/// profil d'un membre sans véhicule.
///
/// Se ferme en renvoyant la plaque du véhicule ajouté.
class DevenirConducteurScreen extends StatelessWidget {
  const DevenirConducteurScreen({super.key});

  static const _raisons = [
    (
      icone: Icons.local_parking,
      titre: 'Réduisez le nombre de places de parking',
      texte: "Chaque passager, c'est une voiture en moins sur le campus",
    ),
    (
      icone: Icons.eco_outlined,
      titre: 'Réduisez votre empreinte CO₂',
      texte:
          'Un geste simple pour la planète en évitant des véhicules en solo.',
    ),
    (
      icone: Icons.person_outline,
      titre: 'Rencontrez des étudiants',
      texte: 'Partagez un moment sympa avec la communauté de votre campus.',
    ),
  ];

  static const _etapes = [
    'Ajoutez votre véhicule en quelques clics',
    'Proposez vos horaires et campus',
    'Acceptez des demandes de passagers',
  ];

  Future<void> _ajouter(BuildContext context) async {
    final plaque = await context.push<String>(AppRoutes.ajouterVehicule);
    if (plaque != null && context.mounted) Navigator.of(context).pop(plaque);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.white,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        title: const Text(
          'Devenir conducteur',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            child: Image.asset(
              'assets/images/onboarding/accueil_1.webp',
              height: 150,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(height: 16),
          _Bloc(
            titre: 'Pourquoi sauter le pas ?',
            children: [
              for (final raison in _raisons)
                _Ligne(
                  pastille: CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.background,
                    child: Icon(
                      raison.icone,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  titre: raison.titre,
                  texte: raison.texte,
                ),
            ],
          ),
          const SizedBox(height: 16),
          _Bloc(
            titre: 'Comment ça fonctionne ?',
            children: [
              for (final (i, etape) in _etapes.indexed)
                _Ligne(
                  pastille: CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.primaryLight,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  titre: etape,
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: () => _ajouter(context),
          child: const Text('Ajouter mon véhicule'),
        ),
      ),
    );
  }
}

/// Carte blanche avec un titre.
class _Bloc extends StatelessWidget {
  const _Bloc({required this.titre, required this.children});

  final String titre;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                titre,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({required this.pastille, required this.titre, this.texte});

  final Widget pastille;
  final String titre;
  final String? texte;

  @override
  Widget build(BuildContext context) {
    final texte = this.texte;

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            pastille,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: TextStyle(
                      fontWeight: texte == null
                          ? FontWeight.w500
                          : FontWeight.w600,
                    ),
                  ),
                  if (texte != null)
                    Text(
                      texte,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
