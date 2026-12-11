import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Modale « connexion requise » (maquette « modale-connexion-requise »),
/// ouverte quand un visiteur touche un trajet.
class ConnexionRequiseSheet extends StatelessWidget {
  const ConnexionRequiseSheet({super.key});

  /// Affiche la modale. Renvoie vrai si l'utilisateur choisit de se
  /// connecter, faux s'il choisit « Plus tard » ou ferme la modale.
  static Future<bool> afficher(BuildContext context) async {
    final seConnecter = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      // Hauteur selon le contenu (grands textes d'accessibilité compris).
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      builder: (_) => const ConnexionRequiseSheet(),
    );
    return seConnecter ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primaryLight,
                child: Icon(Icons.school_outlined, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text(
                'Connectez-vous pour voir ce trajet',
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Le détail des trajets et la réservation sont réservés aux '
              'membres de la communauté universitaire. Connectez-vous ou '
              'créez votre compte avec votre adresse e-mail universitaire.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Se connecter avec mon e-mail universitaire'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border),
              ),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Plus tard'),
            ),
          ],
        ),
      ),
    );
  }
}
