import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/ma_reservation.dart';
import '../models/mon_trajet.dart';
import '../models/passager.dart';
import '../models/trajet_detail.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/detail_trajet_view_model.dart';
import '../widgets/carte_trajet.dart';
import 'mes_reservations.dart' show BadgeReservation;

/// Écran « Détail du trajet » (US15, scénario 3.5.15).
///
/// Même écran pour tous (maquettes 55 à 57) : carte avec « Voir
/// l'itinéraire », horaires, véhicule et places. Un membre voit en plus le
/// conducteur et « Réserver ce trajet ». Le conducteur (`est_conducteur`)
/// voit à la place ses passagers confirmés, les demandes de réservation et
/// les boutons « Modifier le trajet » et « Annuler le trajet ».
///
/// Ouvert depuis l'onglet « Passager » de Mes trajets (US17), avec
/// [reservation] : même écran du point de vue du passager, avec l'état de sa
/// réservation, l'endroit où il monte et « Annuler ma réservation » (A2).
class DetailTrajetScreen extends StatelessWidget {
  const DetailTrajetScreen({
    super.key,
    this.avecFondDeCarte = true,
    this.reservation,
  });

  /// false seulement dans les tests : pas de téléchargement de tuiles.
  final bool avecFondDeCarte;

  /// Réservation du membre sur ce trajet, quand il vient de « Mes
  /// réservations ».
  final MaReservation? reservation;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DetailTrajetViewModel>();
    // le trajet n'est garde que pendant l'etat succes
    final trajet = vm.etat == DetailTrajetEtat.succes ? vm.trajet : null;

    return PopScope<Object?>(
      // Trajet modifié : le retour prévient « Mes trajets », qui se recharge.
      canPop: !vm.modifie,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        context.canPop() ? context.pop(true) : context.go(AppRoutes.trajets);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            reservation != null
                ? 'Ma réservation'
                : trajet?.estConducteur == true
                ? 'Mon trajet'
                : 'Détail du trajet',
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
            : _VueTrajet(
                trajet: trajet,
                vm: vm,
                avecFondDeCarte: avecFondDeCarte,
                reservation: reservation,
              ),
        // toujours visibles en bas, meme quand le detail defile
        bottomNavigationBar: trajet == null
            ? null
            : _BoutonsDuBas(trajet: trajet, reservation: reservation),
      ),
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

/// Contenu du détail, commun au membre, au passager et au conducteur.
class _VueTrajet extends StatelessWidget {
  const _VueTrajet({
    required this.trajet,
    required this.vm,
    required this.avecFondDeCarte,
    this.reservation,
  });

  final TrajetDetail trajet;
  final DetailTrajetViewModel vm;
  final bool avecFondDeCarte;
  final MaReservation? reservation;

  @override
  Widget build(BuildContext context) {
    final conducteur = trajet.estConducteur;
    final reservation = this.reservation;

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
              ?_BandeauStatut.pour(trajet, reservation: reservation),
              _CarteHoraires(trajet: trajet, reservation: reservation),
              if (conducteur) ...[
                _SectionPassagers(trajet: trajet, vm: vm),
                // les demandes ne concernent qu'un trajet encore publie
                if (trajet.publie)
                  _Tuile(
                    icone: Icons.notifications_none,
                    titre: 'Demandes de réservation',
                    sousTitre: 'Acceptez ou refusez les demandes en attente',
                    onTap: () =>
                        context.push(AppRoutes.demandesDe(trajet.idTrajet)),
                  ),
              ] else
                _CarteConducteur(conducteur: trajet.conducteur),
              _CarteVehicule(voiture: trajet.voiture),
              // le passager voit ses places, pas celles qui restent
              if (reservation != null)
                _Tuile(
                  icone: Icons.event_seat_outlined,
                  titre: reservation.placesReservees,
                  sousTitre: 'Votre réservation',
                )
              else
                _CartePlaces(trajet: trajet),
            ],
          ),
        ),
      ],
    );
  }
}

/// Passagers confirmés du conducteur (maquette detail-trajet-conducteur),
/// avec « Voir les passagers » qui ouvre la liste complète (TS38).
class _SectionPassagers extends StatelessWidget {
  const _SectionPassagers({required this.trajet, required this.vm});

  final TrajetDetail trajet;
  final DetailTrajetViewModel vm;

  @override
  Widget build(BuildContext context) {
    final passagers = vm.passagers;

    final Widget contenu;
    if (vm.erreurPassagers) {
      contenu = Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Impossible de charger les passagers.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            TextButton(
              onPressed: vm.chargerPassagers,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    } else if (passagers == null) {
      contenu = const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Chargement des passagers',
          ),
        ),
      );
    } else if (passagers.isEmpty) {
      contenu = const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          "Aucun passager confirmé pour l'instant.",
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    } else {
      contenu = Column(
        children: [
          for (final (i, passager) in passagers.indexed) ...[
            if (i > 0) const Divider(height: 1),
            _LignePassager(passager: passager),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'PASSAGERS CONFIRMÉS',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            TextButton(
              // ecran Passagers de la TS38, avec le trajet pour son en-tete
              onPressed: () => context.push(
                AppRoutes.passagersDe(trajet.idTrajet),
                extra: _pourEnTete(trajet),
              ),
              child: const Text('Voir les passagers'),
            ),
          ],
        ),
        Card(margin: EdgeInsets.zero, child: contenu),
      ],
    );
  }
}

/// Trajet résumé attendu par l'en-tête de l'écran Passagers (TS38).
MonTrajet _pourEnTete(TrajetDetail trajet) => MonTrajet(
  idTrajet: trajet.idTrajet,
  dateHeureDepart: trajet.dateHeureDepart,
  villeDepart: trajet.depart.ville,
  villeArrivee: trajet.arrivee.ville,
  placesLibres: trajet.placesLibres,
  statut: trajet.statut,
  campusDepart: trajet.depart.campus,
  campusArrivee: trajet.arrivee.campus,
);

/// Un passager confirmé : photo, nom, places, point de rendez-vous.
/// Pas de bouton « Contacter » tant que la messagerie n'existe pas, comme
/// sur l'écran Passagers (TS38).
class _LignePassager extends StatelessWidget {
  const _LignePassager({required this.passager});

  final Passager passager;

  @override
  Widget build(BuildContext context) {
    final photo = passager.photoUrl;
    final point = passager.point;
    final rdv = point == null ? 'monte au départ' : 'monte à ${point.adresse}';
    // « Sophie G. » comme sur la maquette
    final nom = passager.nom.isEmpty
        ? passager.prenom
        : '${passager.prenom} ${passager.nom[0].toUpperCase()}.';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primaryLight,
            foregroundImage: photo == null ? null : NetworkImage(photo),
            child: Text(
              passager.initiales,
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
                  nom,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                Text(
                  '${passager.placesAffichees} • $rdv',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ouvre le formulaire (TS28), puis affiche le trajet mis à jour avec une
/// confirmation (maquette 37).
Future<void> _modifier(BuildContext context, TrajetDetail trajet) async {
  final vm = context.read<DetailTrajetViewModel>();
  final misAJour = await context.push<TrajetDetail>(
    AppRoutes.modifierTrajetDe(trajet.idTrajet),
    extra: trajet,
  );
  if (misAJour == null || !context.mounted) return;
  AppSnackBar.succes(context, 'Trajet mis à jour.');
  await vm.mettreAJour(misAJour);
}

/// Bas de l'écran : « Réserver ce trajet » pour un membre, « Modifier » et
/// « Annuler le trajet » pour le conducteur. Rien si le trajet n'est plus
/// publié, ou s'il est complet pour un membre.
class _BoutonsDuBas extends StatelessWidget {
  const _BoutonsDuBas({required this.trajet, this.reservation});

  final TrajetDetail trajet;
  final MaReservation? reservation;

  @override
  Widget build(BuildContext context) {
    final id = trajet.idTrajet;
    final reservation = this.reservation;
    final boutons = <Widget>[
      // passager : seulement l'annulation de sa reservation (A2, US18)
      if (reservation != null && reservation.annulable)
        OutlinedButton(
          onPressed: () => context.push(
            AppRoutes.annulerReservationDe(reservation.idReservation),
            extra: reservation,
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.errorText,
            side: const BorderSide(color: AppColors.errorLight),
          ),
          child: const Text('Annuler ma réservation'),
        ),
      if (trajet.publie && trajet.estConducteur) ...[
        OutlinedButton(
          onPressed: () => _modifier(context, trajet),
          child: const Text('Modifier le trajet'),
        ),
        OutlinedButton(
          onPressed: () =>
              context.push(AppRoutes.annulerTrajetDe(id), extra: trajet),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.errorText,
            side: const BorderSide(color: AppColors.errorLight),
          ),
          child: const Text('Annuler le trajet'),
        ),
      ],
      if (trajet.publie &&
          !trajet.complet &&
          !trajet.estConducteur &&
          reservation == null)
        FilledButton(
          onPressed: () =>
              context.push(AppRoutes.reserverDe(id), extra: trajet),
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

  /// null pour un trajet publié avec des places libres. Pour un passager,
  /// l'état de sa demande remplace « complet » (maquette 62).
  static _BandeauStatut? pour(
    TrajetDetail trajet, {
    MaReservation? reservation,
  }) {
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
    if (reservation != null) {
      return switch (reservation.statut) {
        MaReservation.statutEnAttente => const _BandeauStatut(
          "Demande envoyée : le conducteur doit encore l'accepter.",
          Icons.hourglass_empty,
          AppColors.warningLight,
          AppColors.warning,
        ),
        MaReservation.statutRefusee => const _BandeauStatut(
          'Le conducteur a refusé votre demande. Cherchez un autre trajet.',
          Icons.block,
          AppColors.errorLight,
          AppColors.errorText,
        ),
        MaReservation.statutAnnulee => const _BandeauStatut(
          'Vous avez annulé cette réservation.',
          Icons.cancel_outlined,
          AppColors.border,
          AppColors.textPrimary,
        ),
        _ => null,
      };
    }
    if (trajet.complet) {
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
  const _CarteHoraires({required this.trajet, this.reservation});

  final TrajetDetail trajet;
  final MaReservation? reservation;

  @override
  Widget build(BuildContext context) {
    final montee = reservation?.lieuMontee;
    final etapes = [
      _Etape(
        heure: trajet.dateHeureDepart,
        titre: trajet.depart.nom,
        detail: trajet.depart.adresse,
        montee: montee?.auDepart ?? false,
      ),
      for (final point in trajet.pointsRendezVous)
        _Etape(
          heure: point.heurePassage,
          titre: 'Point de rendez-vous ${point.ordre}',
          detail: point.adresse,
          montee:
              montee != null &&
              !montee.auDepart &&
              montee.adresse == point.adresse,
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
            Row(
              children: [
                Expanded(
                  child: _LigneIcone(
                    icone: Icons.calendar_today_outlined,
                    texte: dateLongue(trajet.dateHeureDepart),
                  ),
                ),
                // le conducteur voit le statut comme dans « Mes trajets »,
                // le passager celui de sa reservation
                if (reservation case final r?)
                  BadgeReservation(reservation: r)
                else if (trajet.estConducteur)
                  _Pastille.statut(trajet),
              ],
            ),
            const SizedBox(height: 12),
            for (final (i, etape) in etapes.indexed)
              _LigneEtape(
                etape: etape,
                premiere: i == 0,
                derniere: i == etapes.length - 1,
              ),
            // le passager comprend qu'il peut monter ailleurs qu'au depart
            if (trajet.pointsRendezVous.isNotEmpty &&
                !trajet.estConducteur &&
                reservation == null)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  "Vous pouvez monter au départ ou à l'un des points de "
                  'rendez-vous : vous le choisirez en réservant.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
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
  const _Etape({
    required this.heure,
    required this.titre,
    required this.detail,
    this.montee = false,
  });

  final DateTime? heure;
  final String titre;
  final String detail;

  /// Vrai si le passager monte ici (sa réservation).
  final bool montee;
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
                  if (etape.montee)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Vous montez ici',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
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

/// Badge de statut du trajet, vu par le conducteur.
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
/// (véhicule, demandes de réservation).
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
