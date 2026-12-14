import 'package:flutter/material.dart';

import '../models/vehicule.dart';
import '../theme/app_colors.dart';

/// Fiche d'un véhicule (maquettes 111 et 112, US37).
///
/// Composant réutilisable : écran « Mon véhicule » depuis le profil, et plus
/// tard détail d'un trajet (Sprint 2). Les actions ne sont affichées que si
/// [peutModifier] est vrai, c'est-à-dire pour le propriétaire.
class FicheVehicule extends StatelessWidget {
  const FicheVehicule({
    super.key,
    required this.vehicule,
    this.peutModifier = false,
    this.onModifier,
    this.onSupprimer,
  });

  final Vehicule vehicule;
  final bool peutModifier;
  final VoidCallback? onModifier;
  final VoidCallback? onSupprimer;

  @override
  Widget build(BuildContext context) {
    final lignes = <(String, String)>[
      if (vehicule.couleur != null) ('Couleur', vehicule.couleur!),
      if (vehicule.annee != null) ('Année', '${vehicule.annee}'),
      // un autre membre ne voit qu'une partie de la plaque (maquette 112)
      (
        'Immatriculation',
        peutModifier
            ? vehicule.plaqueImmatriculation
            : '${masquerPlaque(vehicule.plaqueImmatriculation)} (Partielle)',
      ),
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
              if (peutModifier) ...[
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: onModifier,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Modifier mon véhicule'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: onSupprimer,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Supprimer le véhicule'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  static String _places(int n) => n > 1 ? '$n places' : '$n place';

  /// AB-123-CD devient AB-•••-CD. Une plaque d'un autre format garde
  /// seulement ses deux premiers et ses deux derniers caractères.
  static String masquerPlaque(String plaque) {
    final siv = RegExp(r'^([A-Z]{2})-\d{3}-([A-Z]{2})$').firstMatch(plaque);
    if (siv != null) return '${siv[1]}-•••-${siv[2]}';
    if (plaque.length <= 4) return '•' * plaque.length;
    return '${plaque.substring(0, 2)}'
        '${'•' * (plaque.length - 4)}'
        '${plaque.substring(plaque.length - 2)}';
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
