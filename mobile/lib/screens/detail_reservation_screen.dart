import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/ma_reservation.dart';
import '../models/mon_trajet.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import 'mes_reservations.dart';
import 'mes_trajets_screen.dart' show dateCourte;

/// Détail d'une réservation (US17, maquette 64), ouvert depuis l'onglet
/// « Passager » de Mes trajets. La réservation est passée par la liste.
///
/// « Voir le trajet » ouvre le détail du trajet (TS34). « Annuler ma
/// réservation » ouvre l'annulation (US18, TS50) pour une demande en attente
/// ou acceptée d'un trajet à venir (A2).
class DetailReservationScreen extends StatelessWidget {
  const DetailReservationScreen({super.key, required this.reservation});

  final MaReservation reservation;

  @override
  Widget build(BuildContext context) {
    final trajet = reservation.trajet;
    final textTheme = Theme.of(context).textTheme;
    final message = _message(reservation);

    return Scaffold(
      appBar: AppBar(title: const Text('Ma réservation')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dateCourte(trajet.dateHeureDepart, DateTime.now()),
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              BadgeReservation(reservation: reservation),
            ],
          ),
          if (message != null) ...[
            const SizedBox(height: 12),
            _Encart(texte: message.$1, fond: message.$2, couleur: message.$3),
          ],
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Ligne(
                    icone: Icons.trip_origin,
                    couleur: AppColors.primary,
                    titre: trajet.depart,
                    detail: 'Départ à ${_heure(trajet.dateHeureDepart)}',
                  ),
                  if (!reservation.lieuMontee.auDepart)
                    _Ligne(
                      icone: Icons.place_outlined,
                      couleur: AppColors.info,
                      titre: 'Vous montez ici',
                      detail: [
                        reservation.lieuMontee.adresse,
                        if (reservation.lieuMontee.heure case final h?)
                          'vers ${_heure(h)}',
                      ].join(', '),
                    ),
                  _Ligne(
                    icone: Icons.flag_outlined,
                    couleur: AppColors.textSecondary,
                    titre: trajet.arrivee,
                    detail: 'Arrivée vers ${_heure(trajet.dateHeureArrivee)}',
                    derniere: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: AvatarConducteur(trajet: trajet),
              title: Text(trajet.prenomConducteur),
              subtitle: const Text('Conducteur'),
              trailing: Text(
                reservation.placesReservees,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),
          if (reservation.lieuMontee.auDepart) ...[
            const SizedBox(height: 12),
            Text(
              'Vous montez au départ : ${reservation.lieuMontee.adresse}.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                onPressed: () =>
                    context.push(AppRoutes.trajetDe(trajet.idTrajet)),
                icon: const Icon(Icons.directions_car_outlined),
                label: const Text('Voir le trajet'),
              ),
              if (reservation.annulable) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => context.push(
                    AppRoutes.annulerReservationDe(reservation.idReservation),
                    extra: reservation,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                  ),
                  child: const Text('Annuler ma réservation'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Encart sous la date selon l'état (maquette 62 pour une demande en attente).
(String, Color, Color)? _message(MaReservation reservation) {
  if (reservation.trajet.statut == MonTrajet.statutAnnule) {
    return (
      'Le conducteur a annulé ce trajet.',
      AppColors.errorLight,
      AppColors.errorText,
    );
  }
  return switch (reservation.statut) {
    MaReservation.statutEnAttente when reservation.aVenir => (
      "Demande envoyée : le conducteur doit encore l'accepter.",
      AppColors.warningLight,
      AppColors.warning,
    ),
    MaReservation.statutRefusee => (
      'Le conducteur a refusé votre demande. Cherchez un autre trajet.',
      AppColors.errorLight,
      AppColors.errorText,
    ),
    _ => null,
  };
}

String _heure(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:'
    '${d.minute.toString().padLeft(2, '0')}';

class _Encart extends StatelessWidget {
  const _Encart({
    required this.texte,
    required this.fond,
    required this.couleur,
  });

  final String texte;
  final Color fond;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(texte, style: TextStyle(color: couleur)),
    );
  }
}

/// Une étape du trajet : icône, lieu et heure.
class _Ligne extends StatelessWidget {
  const _Ligne({
    required this.icone,
    required this.couleur,
    required this.titre,
    required this.detail,
    this.derniere = false,
  });

  final IconData icone;
  final Color couleur;
  final String titre;
  final String detail;
  final bool derniere;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: derniere ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 20, color: couleur),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titre,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  detail,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
