import 'package:flutter/material.dart';

import '../models/vehicule.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';

/// Fiche d'un véhicule (maquettes 111 et 112, US37).
///
/// Composant réutilisable : écran « Mon véhicule » depuis le profil, et plus
/// tard détail d'un trajet (Sprint 2). La plaque n'est affichée que si
/// [peutModifier] est vrai, c'est-à-dire pour le propriétaire.
class FicheVehicule extends StatelessWidget {
  const FicheVehicule({
    super.key,
    required this.vehicule,
    this.peutModifier = false,
  });

  final Vehicule vehicule;
  final bool peutModifier;

  @override
  Widget build(BuildContext context) {
    final lignes = <(String, String)>[
      if (vehicule.couleur != null) ('Couleur', vehicule.couleur!),
      if (vehicule.annee != null) ('Année', '${vehicule.annee}'),
      // la plaque n'est montree qu'au proprietaire, un autre membre n'en a pas besoin
      if (peutModifier) ('Immatriculation', vehicule.plaqueImmatriculation),
      if (vehicule.vignetteCritair != null)
        ("Crit'Air", 'Catégorie ${vehicule.vignetteCritair}'),
      if (vehicule.nbPlaces != null)
        ('Nombre de places', _places(vehicule.nbPlaces!)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Photo(url: vehicule.photoUrl, nom: vehicule.nomComplet),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicule.nomComplet,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      for (final (libelle, valeur) in lignes)
                        _Ligne(libelle: libelle, valeur: valeur),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _places(int n) => n > 1 ? '$n places' : '$n place';
}

/// Actions du propriétaire, à placer en bas de l'écran (maquette 111).
class ActionsVehicule extends StatelessWidget {
  const ActionsVehicule({
    super.key,
    required this.onModifier,
    required this.onSupprimer,
    this.messageSucces,
  });

  final VoidCallback onModifier;
  final VoidCallback onSupprimer;

  /// Confirmation affichée au-dessus des boutons (maquette 110).
  final String? messageSucces;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (messageSucces != null)
            MessageTemporaire(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SuccessMessage(messageSucces!),
              ),
            ),
          FilledButton.icon(
            onPressed: onModifier,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Modifier mon véhicule'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onSupprimer,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
            ),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Supprimer le véhicule'),
          ),
        ],
      ),
    );
  }
}

/// Photo du véhicule, ou une icône si le conducteur n'en a pas mis.
class _Photo extends StatelessWidget {
  const _Photo({required this.url, required this.nom});

  final String? url;
  final String nom;

  @override
  Widget build(BuildContext context) {
    const icone = Center(
      child: Icon(
        Icons.directions_car_filled_outlined,
        size: 72,
        color: AppColors.primary,
      ),
    );

    return Container(
      height: 220,
      color: AppColors.primaryLight,
      child: url == null
          ? icone
          : Image.network(
              url!,
              fit: BoxFit.cover,
              semanticLabel: 'Photo du véhicule $nom',
              errorBuilder: (context, error, stack) => icone,
            ),
    );
  }
}

/// Une ligne « libellé : valeur » de la fiche.
class _Ligne extends StatelessWidget {
  const _Ligne({required this.libelle, required this.valeur});

  final String libelle;
  final String valeur;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(libelle, style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(width: 16),
          // la valeur passe a la ligne au lieu de deborder (grande police)
          Expanded(
            child: Text(
              valeur,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
