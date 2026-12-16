import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/trajet_detail.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/detail_trajet_view_model.dart';
import '../widgets/carte_trajet.dart';

/// Écran « Détail du trajet » (US15, scénario 3.5.15).
///
/// Vu par un membre (maquettes 55 à 57) : carte, horaires, conducteur,
/// véhicule et places. Vu par le conducteur (`est_conducteur`) : ses
/// actions « Voir les passagers », « Modifier » et « Annuler le trajet ».
class DetailTrajetScreen extends StatelessWidget {
  const DetailTrajetScreen({super.key, this.avecFondDeCarte = true});

  /// false seulement dans les tests : pas de téléchargement de tuiles.
  final bool avecFondDeCarte;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DetailTrajetViewModel>();
    // le trajet n'est garde que pendant l'etat succes
    final trajet = vm.etat == DetailTrajetEtat.succes ? vm.trajet : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          trajet?.estConducteur == true ? 'Mon trajet' : 'Détail du trajet',
        ),
      ),
      body: vm.etat == DetailTrajetEtat.erreur
          ? _Erreur(vm: vm)
          : trajet == null
          ? const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Chargement du trajet',
              ),
            )
          : trajet.estConducteur
          ? _VueConducteur(trajet: trajet)
          : _VuePassager(trajet: trajet, avecFondDeCarte: avecFondDeCarte),
      // toujours visibles en bas, meme quand le detail defile
      bottomNavigationBar: trajet == null ? null : _BoutonsDuBas(trajet: trajet),
    );
  }
}

/// Erreur : « Réessayer », sauf pour un trajet introuvable (A1).
class _Erreur extends StatelessWidget {
  const _Erreur({required this.vm});

  final DetailTrajetViewModel vm;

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

/// Détail vu par un membre qui n'est pas le conducteur (maquettes 55 à 57).
class _VuePassager extends StatelessWidget {
  const _VuePassager({required this.trajet, required this.avecFondDeCarte});

  final TrajetDetail trajet;
  final bool avecFondDeCarte;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        _ApercuCarte(trajet: trajet, avecFondDeCarte: avecFondDeCarte),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              ?_BandeauStatut.pour(trajet),
              _CarteHoraires(trajet: trajet),
              _CarteConducteur(conducteur: trajet.conducteur),
              _CarteVehicule(voiture: trajet.voiture),
              _CartePlaces(trajet: trajet),
            ],
          ),
        ),
      ],
    );
  }
}

/// Détail vu par le conducteur (maquette detail-trajet-conducteur).
class _VueConducteur extends StatelessWidget {
  const _VueConducteur({required this.trajet});

  final TrajetDetail trajet;

  @override
  Widget build(BuildContext context) {
    final reservees = trajet.placesReservees;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            ?_BandeauStatut.pour(trajet),
            _EnTeteConducteur(trajet: trajet),
            _Tuile(
              icone: Icons.people_outline,
              titre: 'Voir les passagers',
              sousTitre: switch (reservees) {
                0 => 'Aucune place réservée',
                1 => '1 place réservée',
                _ => '$reservees places réservées',
              },
              onTap: () =>
                  context.push(AppRoutes.passagersDe(trajet.idTrajet)),
            ),
            _Tuile(
              icone: Icons.location_on_outlined,
              titre: "Voir l'itinéraire",
              sousTitre: distanceEtDuree(trajet),
              onTap: () =>
                  context.push(AppRoutes.itineraireDe(trajet.idTrajet)),
            ),
            _CarteVehicule(voiture: trajet.voiture),
          ],
        ),
      ],
    );
  }
}

/// Bas de l'écran : « Réserver ce trajet » pour un membre, « Modifier » et
/// « Annuler le trajet » pour le conducteur. Rien si le trajet n'est plus
/// publié, ou s'il est complet pour un membre.
class _BoutonsDuBas extends StatelessWidget {
  const _BoutonsDuBas({required this.trajet});

  final TrajetDetail trajet;

  @override
  Widget build(BuildContext context) {
    final id = trajet.idTrajet;
    final boutons = <Widget>[
      if (trajet.publie && trajet.estConducteur) ...[
        OutlinedButton(
          onPressed: () => context.push(AppRoutes.modifierTrajetDe(id)),
          child: const Text('Modifier le trajet'),
        ),
        OutlinedButton(
          onPressed: () => context.push(AppRoutes.annulerTrajetDe(id)),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.errorText,
            side: const BorderSide(color: AppColors.errorLight),
          ),
          child: const Text('Annuler le trajet'),
        ),
      ],
      if (trajet.publie && !trajet.complet && !trajet.estConducteur)
        FilledButton(
          onPressed: () => context.push(AppRoutes.reserverDe(id)),
          child: const Text('Réserver ce trajet'),
        ),
    ];
    if (boutons.isEmpty) return const SizedBox.shrink();

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: boutons,
          ),
        ),
      ),
    );
  }
}

/// Bandeau d'un trajet annulé, terminé ou complet (A1).
class _BandeauStatut extends StatelessWidget {
  const _BandeauStatut(this.message, this.icone, this.fond, this.texte);

  final String message;
  final IconData icone;
  final Color fond;
  final Color texte;

  /// null pour un trajet publié avec des places libres.
  static _BandeauStatut? pour(TrajetDetail trajet) {
    if (trajet.annule) {
      return const _BandeauStatut(
        'Ce trajet a été annulé.',
        Icons.cancel_outlined,
        AppColors.errorLight,
        AppColors.errorText,
      );
    }
    if (trajet.termine) {
      return const _BandeauStatut(
        'Ce trajet est terminé.',
        Icons.check_circle_outline,
        AppColors.border,
        AppColors.textPrimary,
      );
    }
    // le conducteur voit deja « Complet » dans son en-tete
    if (trajet.complet && !trajet.estConducteur) {
      return const _BandeauStatut(
        "Ce trajet est complet : il n'y a plus de place libre.",
        Icons.info_outline,
        AppColors.warningLight,
        AppColors.warning,
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: fond,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icone, color: texte, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: texte, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aperçu de la carte avec le bouton « Voir l'itinéraire » (maquette 55).
class _ApercuCarte extends StatelessWidget {
  const _ApercuCarte({required this.trajet, required this.avecFondDeCarte});

  final TrajetDetail trajet;
  final bool avecFondDeCarte;

  @override
  Widget build(BuildContext context) {
    return Stack(
      // la carte prend toute la largeur de l'ecran
      fit: StackFit.passthrough,
      children: [
        CarteTrajet(
          depart: trajet.depart.position,
          arrivee: trajet.arrivee.position,
          pointsRendezVous: [
            for (final point in trajet.pointsRendezVous) point.position,
          ],
          hauteur: 140,
          // carte figee : on zoome et on se deplace sur l'ecran itineraire
          interactive: false,
          avecFondDeCarte: avecFondDeCarte,
        ),
        Positioned(
          right: 16,
          bottom: 28,
          child: FilledButton.icon(
            onPressed: () =>
                context.push(AppRoutes.itineraireDe(trajet.idTrajet)),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.primary,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: const StadiumBorder(),
              elevation: 2,
            ),
            icon: const Icon(Icons.location_on_outlined, size: 18),
            label: const Text("Voir l'itinéraire"),
          ),
        ),
      ],
    );
  }
}

/// Date, horaires, départ, points de rendez-vous et arrivée (maquette 55).
class _CarteHoraires extends StatelessWidget {
  const _CarteHoraires({required this.trajet});

  final TrajetDetail trajet;

  @override
  Widget build(BuildContext context) {
    final etapes = [
      _Etape(
        heure: trajet.dateHeureDepart,
        titre: trajet.depart.nom,
        detail: trajet.depart.adresse,
      ),
      for (final point in trajet.pointsRendezVous)
        _Etape(
          heure: point.heurePassage,
          titre: 'Rendez-vous ${point.ordre}',
          detail: point.adresse,
        ),
      _Etape(
        heure: trajet.dateHeureArrivee,
        titre: trajet.arrivee.nom,
        detail: trajet.arrivee.adresse,
      ),
    ];

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _LigneIcone(
              icone: Icons.calendar_today_outlined,
              texte: dateLongue(trajet.dateHeureDepart),
            ),
            const SizedBox(height: 12),
            for (final (i, etape) in etapes.indexed)
              _LigneEtape(
                etape: etape,
                premiere: i == 0,
                derniere: i == etapes.length - 1,
              ),
            const Divider(height: 24),
            _LigneIcone(
              icone: Icons.schedule,
              texte: distanceEtDuree(trajet, dureeDabord: true),
            ),
          ],
        ),
      ),
    );
  }
}

class _Etape {
  const _Etape({required this.heure, required this.titre, required this.detail});

  final DateTime? heure;
  final String titre;
  final String detail;
}

/// Une étape de la frise : pastille verte, trait vers l'étape suivante.
class _LigneEtape extends StatelessWidget {
  const _LigneEtape({
    required this.etape,
    required this.premiere,
    required this.derniere,
  });

  final _Etape etape;
  final bool premiere;
  final bool derniere;

  @override
  Widget build(BuildContext context) {
    final heure = etape.heure;
    final titre = heure == null
        ? etape.titre
        : '${heureMinute(heure)} • ${etape.titre}';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 16,
            child: Column(
              children: [
                // petit trait au dessus pour relier a l'etape d'avant
                Container(
                  width: 2,
                  height: 4,
                  color: premiere ? Colors.transparent : AppColors.primary,
                ),
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: derniere ? Colors.transparent : AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: derniere ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    etape.detail,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Photo (ou initiale) et nom du conducteur. Les notes arrivent en V2.
class _CarteConducteur extends StatelessWidget {
  const _CarteConducteur({required this.conducteur});

  final ConducteurTrajet conducteur;

  @override
  Widget build(BuildContext context) {
    final photo = conducteur.photoUrl;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.primaryLight,
              foregroundImage: photo == null ? null : NetworkImage(photo),
              child: Text(
                conducteur.initiale,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conducteur.nomCourt,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const Text(
                    'Conducteur',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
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

/// Véhicule du trajet. Ouvre sa fiche (TS19) quand la plaque est connue.
class _CarteVehicule extends StatelessWidget {
  const _CarteVehicule({required this.voiture});

  final VoitureTrajet voiture;

  @override
  Widget build(BuildContext context) {
    final plaque = voiture.plaque;
    final critair = voiture.vignetteCritair;

    return _Tuile(
      icone: Icons.directions_car_outlined,
      titre: voiture.nom,
      sousTitre: critair == null ? null : "Crit'Air $critair",
      onTap: plaque == null
          ? null
          : () => context.push(AppRoutes.vehiculeDe(plaque)),
    );
  }
}

/// « Places disponibles 1 / 3 » (maquette 55).
class _CartePlaces extends StatelessWidget {
  const _CartePlaces({required this.trajet});

  final TrajetDetail trajet;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Semantics(
          label:
              '${trajet.placesLibres} places disponibles sur '
              '${trajet.placesProposees}',
          excludeSemantics: true,
          child: Column(
            children: [
              const Text(
                'Places disponibles',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                '${trajet.placesLibres} / ${trajet.placesProposees}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// En-tête du conducteur : trajet, statut, départ, rendez-vous et places.
class _EnTeteConducteur extends StatelessWidget {
  const _EnTeteConducteur({required this.trajet});

  final TrajetDetail trajet;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Semantics(
                    label:
                        'De ${trajet.depart.nom} à ${trajet.arrivee.nom}',
                    excludeSemantics: true,
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      children: [
                        Text(
                          trajet.depart.nom,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        Text(
                          trajet.arrivee.nom,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _Pastille.statut(trajet),
              ],
            ),
            _LigneIcone(
              icone: Icons.calendar_today_outlined,
              texte:
                  '${jourDuTrajet(trajet.dateHeureDepart, DateTime.now())} • '
                  'Départ à ${heureMinute(trajet.dateHeureDepart)}',
            ),
            // sans point de rendez-vous, les passagers montent au depart
            if (trajet.pointsRendezVous.isEmpty)
              _LigneIcone(
                icone: Icons.location_on_outlined,
                texte: 'Départ : ${trajet.depart.adresse}',
              )
            else
              for (final point in trajet.pointsRendezVous)
                _LigneIcone(
                  icone: Icons.location_on_outlined,
                  texte: 'RDV : ${point.adresse}',
                ),
            Row(
              children: [
                Expanded(
                  child: _LigneIcone(
                    icone: Icons.person_outline,
                    texte:
                        '${trajet.placesReservees} '
                        'place${trajet.placesReservees > 1 ? 's' : ''} '
                        'réservée${trajet.placesReservees > 1 ? 's' : ''} '
                        'sur ${trajet.placesProposees}',
                  ),
                ),
                if (trajet.publie) _Pastille.places(trajet),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Petite étiquette colorée : statut du trajet ou places libres.
class _Pastille extends StatelessWidget {
  const _Pastille(this.libelle, this.fond, this.texte);

  final String libelle;
  final Color fond;
  final Color texte;

  /// Couleurs des badges de « Mes trajets » (maquette 33).
  factory _Pastille.statut(TrajetDetail trajet) => switch (trajet.statut) {
    TrajetDetail.statutAnnule => const _Pastille(
      'Annulé',
      AppColors.errorLight,
      AppColors.errorText,
    ),
    TrajetDetail.statutTermine => const _Pastille(
      'Terminé',
      AppColors.border,
      AppColors.textSecondary,
    ),
    _ when trajet.complet => const _Pastille(
      'Complet',
      AppColors.warningLight,
      AppColors.warning,
    ),
    _ => const _Pastille('Actif', AppColors.primaryLight, AppColors.primary),
  };

  factory _Pastille.places(TrajetDetail trajet) => switch (trajet.placesLibres) {
    0 => const _Pastille('Complet', AppColors.warningLight, AppColors.warning),
    1 => const _Pastille('1 place libre', AppColors.infoLight, AppColors.info),
    final n => _Pastille('$n places libres', AppColors.infoLight, AppColors.info),
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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

/// Carte cliquable avec une icône ronde, un titre et un chevron
/// (« Voir les passagers », « Voir l'itinéraire », véhicule).
class _Tuile extends StatelessWidget {
  const _Tuile({
    required this.icone,
    required this.titre,
    this.sousTitre,
    this.onTap,
  });

  final IconData icone;
  final String titre;
  final String? sousTitre;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final sousTitre = this.sousTitre;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  shape: BoxShape.circle,
                ),
                child: Icon(icone, size: 20, color: AppColors.textPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titre,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    if (sousTitre != null)
                      Text(
                        sousTitre,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),
              if (onTap != null)
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icône grise suivie d'un texte secondaire.
class _LigneIcone extends StatelessWidget {
  const _LigneIcone({required this.icone, required this.texte});

  final IconData icone;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icone, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texte,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// « 08:15 ».
String heureMinute(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}';

/// « 14 km • 20 min » (ou « 20 min • 14 km » avec [dureeDabord]).
String distanceEtDuree(TrajetDetail trajet, {bool dureeDabord = false}) {
  final km = trajet.distanceKm;
  // 14 km, 6,4 km
  final distance = km == km.roundToDouble()
      ? '${km.round()} km'
      : '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
  final minutes = trajet.dureeMinutes;
  final duree = minutes < 60
      ? '$minutes min'
      : '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, '0')}';
  return dureeDabord ? '$duree • $distance' : '$distance • $duree';
}

const _joursLongs = [
  'Lundi',
  'Mardi',
  'Mercredi',
  'Jeudi',
  'Vendredi',
  'Samedi',
  'Dimanche',
];

const _mois = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

/// « Jeudi 17 décembre ».
String dateLongue(DateTime date) =>
    '${_joursLongs[date.weekday - 1]} ${date.day} ${_mois[date.month - 1]}';

/// « Aujourd'hui », « Demain » ou « Jeudi 17 décembre ».
String jourDuTrajet(DateTime date, DateTime maintenant) {
  // en utc pour que le passage a l'heure d'ete ne fausse pas l'ecart
  final jour = DateTime.utc(date.year, date.month, date.day);
  final aujourdHui = DateTime.utc(
    maintenant.year,
    maintenant.month,
    maintenant.day,
  );
  return switch (jour.difference(aujourdHui).inDays) {
    0 => "Aujourd'hui",
    1 => 'Demain',
    _ => dateLongue(date),
  };
}
