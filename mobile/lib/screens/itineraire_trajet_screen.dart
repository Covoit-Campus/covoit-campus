import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/itineraire_trajet.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../theme/app_theme.dart';
import '../view_models/itineraire_trajet_view_model.dart';
import '../widgets/carte_trajet.dart';
import 'detail_trajet_screen.dart' show heureMinute;

/// Écran « Itinéraire du trajet » (US26, scénario 3.5.26, maquette 83).
///
/// Carte avec le tracé, le départ, l'arrivée et les points de rendez-vous
/// numérotés, puis les étapes avec leurs heures, la distance et la durée.
/// Sans tracé (E1), les étapes restent affichées en texte.
class ItineraireTrajetScreen extends StatelessWidget {
  const ItineraireTrajetScreen({super.key, this.avecFondDeCarte = true});

  /// false seulement dans les tests : pas de téléchargement de tuiles.
  final bool avecFondDeCarte;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ItineraireTrajetViewModel>();
    final itineraire = vm.etat == ItineraireTrajetEtat.succes
        ? vm.itineraire
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Itinéraire du trajet')),
      body: vm.etat == ItineraireTrajetEtat.erreur
          ? _Erreur(vm: vm)
          : itineraire == null
          ? const Center(
              child: CircularProgressIndicator(
                semanticsLabel: "Chargement de l'itinéraire",
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (itineraire.trace case final trace?)
                  CarteTrajet(
                    depart: itineraire.depart.position,
                    arrivee: itineraire.arrivee.position,
                    pointsRendezVous: [
                      for (final point in itineraire.pointsRendezVous)
                        point.position,
                    ],
                    trace: trace,
                    hauteur: 360,
                    avecFondDeCarte: avecFondDeCarte,
                  )
                else
                  _CarteIndisponible(
                    message:
                        itineraire.messageTrace ??
                        "La carte n'est pas disponible pour le moment.",
                  ),
                const SizedBox(height: 14),
                _CarteEtapes(itineraire: itineraire),
              ],
            ),
    );
  }
}

/// Erreur de chargement : « Réessayer », sauf pour un trajet introuvable.
class _Erreur extends StatelessWidget {
  const _Erreur({required this.vm});

  final ItineraireTrajetViewModel vm;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ErrorMessage(vm.messageErreur ?? 'Une erreur est survenue.'),
            const SizedBox(height: 16),
            if (vm.introuvable)
              OutlinedButton(
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.trajets),
                child: const Text('Retour'),
              )
            else
              FilledButton.icon(
                onPressed: vm.reessayer,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
          ],
        ),
      ),
    );
  }
}

/// E1 : OSRM n'a pas donné de tracé. Le message remplace la carte.
class _CarteIndisponible extends StatelessWidget {
  const _CarteIndisponible({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.map_outlined,
            size: 40,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 12),
          ErrorMessage(message),
          const SizedBox(height: 8),
          const Text(
            'Les étapes du trajet restent affichées ci-dessous.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// Départ, arrêts et arrivée avec leurs heures, puis distance et durée.
class _CarteEtapes extends StatelessWidget {
  const _CarteEtapes({required this.itineraire});

  final ItineraireTrajet itineraire;

  @override
  Widget build(BuildContext context) {
    final points = itineraire.pointsRendezVous;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            _LigneEtape(
              couleur: AppColors.primary,
              titre: 'Départ : ${itineraire.depart.nom}',
              detail: itineraire.depart.adresse,
              heure: itineraire.dateHeureDepart,
            ),
            // A1 : aucun arret entre le depart et l'arrivee
            if (itineraire.direct)
              const Padding(
                padding: EdgeInsets.only(left: 24),
                child: Text(
                  'Itinéraire direct, sans arrêt',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              for (final point in points)
                _LigneEtape(
                  couleur: AppColors.warning,
                  // numero si plusieurs points, comme sur la carte
                  titre: points.length > 1
                      ? 'Point de rendez-vous ${point.ordre} : ${point.adresse}'
                      : 'Point de rendez-vous : ${point.adresse}',
                  detail: 'Des passagers peuvent monter ici',
                  heure: point.heurePassage,
                ),
            _LigneEtape(
              couleur: AppColors.error,
              titre: 'Arrivée : ${itineraire.arrivee.nom}',
              detail: itineraire.arrivee.adresse,
              heure: itineraire.dateHeureArrivee,
            ),
            const Divider(height: 1),
            // passe a la ligne sur un petit ecran plutot que de deborder
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _Pastille(
                  itineraire.texteDistance,
                  AppColors.infoLight,
                  AppColors.info,
                ),
                _Pastille(
                  '${itineraire.texteDuree} estimées',
                  AppColors.primaryLight,
                  AppColors.primary,
                ),
                const Text(
                  '© OpenStreetMap',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Une étape : pastille de couleur, lieu, précision et heure à droite.
class _LigneEtape extends StatelessWidget {
  const _LigneEtape({
    required this.couleur,
    required this.titre,
    required this.detail,
    required this.heure,
  });

  final Color couleur;
  final String titre;
  final String detail;
  final DateTime? heure;

  @override
  Widget build(BuildContext context) {
    final heure = this.heure;

    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titre, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                detail,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        if (heure != null) ...[
          const SizedBox(width: 12),
          Text(
            heureMinute(heure),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ],
      ],
    );
  }
}

/// Badge de la maquette : distance en bleu, durée en vert.
class _Pastille extends StatelessWidget {
  const _Pastille(this.libelle, this.fond, this.texte);

  final String libelle;
  final Color fond;
  final Color texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        libelle,
        style: TextStyle(
          color: texte,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
