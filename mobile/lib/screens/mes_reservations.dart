import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/ma_reservation.dart';
import '../models/mon_trajet.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../view_models/mes_reservations_view_model.dart';
import '../widgets/liste_a_venir.dart';
import 'mes_trajets_screen.dart' show dateCourte;

/// Onglet « Passager » de Mes trajets (US17, maquettes 61 à 63) : les
/// réservations du membre, « À venir » ou « Passés », avec leur état. Même
/// écran que l'onglet « Conducteur », du point de vue du passager.
class ListeReservations extends StatelessWidget {
  const ListeReservations({super.key});

  @override
  Widget build(BuildContext context) {
    return ListeAVenir<MaReservation>(
      vm: context.watch<MesReservationsViewModel>(),
      chargement: 'Chargement de vos réservations',
      aucun: const _AucuneReservation(),
      aucunAVenir: "Vous n'avez aucune réservation à venir.",
      aucunPasse: "Vous n'avez pas encore de réservation passée.",
      carte: (context, reservation) => CarteReservation(
        reservation: reservation,
        // A2 : detail de la reservation, d'ou on peut l'annuler
        onTap: () => context.push(
          AppRoutes.reservationDe(reservation.idReservation),
          extra: reservation,
        ),
      ),
    );
  }
}

/// A1 : le membre n'a jamais réservé.
class _AucuneReservation extends StatelessWidget {
  const _AucuneReservation();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.event_seat_outlined,
              size: 56,
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
            Text(
              "Vous n'avez aucune réservation.",
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Trouvez un trajet vers votre campus et réservez une place.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => context.go(AppRoutes.home),
              icon: const Icon(Icons.search),
              label: const Text('Rechercher un trajet'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Une carte de la liste (maquette 61) : date, état, trajet, conducteur et
/// places réservées.
class CarteReservation extends StatelessWidget {
  const CarteReservation({super.key, required this.reservation, this.onTap});

  final MaReservation reservation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final trajet = reservation.trajet;

    return CarteAVenir(
      date: dateCourte(trajet.dateHeureDepart, DateTime.now()),
      badge: BadgeReservation(reservation: reservation),
      depart: trajet.depart,
      arrivee: trajet.arrivee,
      onTap: onTap,
      bas: Row(
        children: [
          AvatarConducteur(trajet: trajet, rayon: 14),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              trajet.prenomConducteur,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            reservation.placesReservees,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// Photo du conducteur, ou l'initiale de son prénom.
class AvatarConducteur extends StatelessWidget {
  const AvatarConducteur({super.key, required this.trajet, this.rayon = 20});

  final TrajetReserve trajet;
  final double rayon;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: rayon,
        backgroundColor: AppColors.primaryLight,
        foregroundImage: trajet.photoConducteur == null
            ? null
            : NetworkImage(trajet.photoConducteur!),
        child: Text(
          trajet.initiale,
          style: TextStyle(
            color: AppColors.primary,
            fontSize: rayon * 0.8,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// État de la réservation (maquettes 61 à 63). Un trajet annulé par le
/// conducteur ou terminé l'emporte sur une réservation acceptée.
class BadgeReservation extends StatelessWidget {
  const BadgeReservation({super.key, required this.reservation});

  final MaReservation reservation;

  /// Libellé, fond et couleur du texte.
  static (String, Color, Color) style(MaReservation reservation) {
    final statutTrajet = reservation.trajet.statut;
    final active =
        reservation.statut == MaReservation.statutEnAttente ||
        reservation.statut == MaReservation.statutAcceptee;
    return switch (reservation.statut) {
      _ when active && statutTrajet == MonTrajet.statutAnnule => (
        'Trajet annulé',
        AppColors.errorLight,
        AppColors.errorText,
      ),
      MaReservation.statutAcceptee
          when statutTrajet == MonTrajet.statutTermine =>
        ('Effectué', AppColors.border, AppColors.textSecondary),
      MaReservation.statutAcceptee => (
        'Acceptée',
        AppColors.primaryLight,
        AppColors.primary,
      ),
      MaReservation.statutEnAttente => (
        'En attente',
        AppColors.warningLight,
        AppColors.warning,
      ),
      MaReservation.statutRefusee => (
        'Refusée',
        AppColors.errorLight,
        AppColors.errorText,
      ),
      _ => ('Annulée', AppColors.border, AppColors.textSecondary),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (libelle, fond, texte) = style(reservation);
    return BadgeEtat(libelle: libelle, fond: fond, couleur: texte);
  }
}
