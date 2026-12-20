import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/ma_reservation.dart';
import '../models/mon_trajet.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/mes_reservations_view_model.dart';
import 'mes_trajets_screen.dart' show dateCourte;

/// Onglet « Passager » de Mes trajets (US17, maquettes 61 à 63) : les
/// réservations du membre, « À venir » ou « Passés », avec leur état.
class ListeReservations extends StatelessWidget {
  const ListeReservations({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MesReservationsViewModel>();

    return switch (vm.etat) {
      MesReservationsEtat.chargement => const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Chargement de vos réservations',
        ),
      ),
      MesReservationsEtat.erreur => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ErrorMessage(vm.messageErreur ?? 'Une erreur est survenue.'),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: vm.reessayer,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      ),
      MesReservationsEtat.succes when vm.aucune => const _AucuneReservation(),
      MesReservationsEtat.succes => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _Filtres(passes: vm.passes, onChoisir: vm.afficherPasses),
          ),
          Expanded(child: _Liste(vm: vm)),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: _BoutonRechercher(),
          ),
        ],
      ),
    };
  }
}

/// Boutons « À venir » et « Passés » (maquettes 61 et 63).
class _Filtres extends StatelessWidget {
  const _Filtres({required this.passes, required this.onChoisir});

  final bool passes;
  final ValueChanged<bool> onChoisir;

  @override
  Widget build(BuildContext context) {
    Widget bouton(String libelle, bool valeur) {
      final choisi = passes == valeur;
      final style = ButtonStyle(
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        minimumSize: const WidgetStatePropertyAll(Size.fromHeight(40)),
        side: WidgetStatePropertyAll(
          BorderSide(color: choisi ? AppColors.primary : AppColors.border),
        ),
      );
      return Expanded(
        child: Semantics(
          selected: choisi,
          child: choisi
              ? FilledButton(
                  onPressed: () => onChoisir(valeur),
                  style: style,
                  child: Text(libelle),
                )
              : OutlinedButton(
                  onPressed: () => onChoisir(valeur),
                  style: style.copyWith(
                    foregroundColor: const WidgetStatePropertyAll(
                      AppColors.textSecondary,
                    ),
                    backgroundColor: const WidgetStatePropertyAll(
                      AppColors.white,
                    ),
                  ),
                  child: Text(libelle),
                ),
        ),
      );
    }

    return Row(
      children: [
        bouton('À venir', false),
        const SizedBox(width: 12),
        bouton('Passés', true),
      ],
    );
  }
}

/// Liste du bouton choisi, avec la page suivante au défilement.
class _Liste extends StatelessWidget {
  const _Liste({required this.vm});

  final MesReservationsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final reservations = vm.reservations;

    if (reservations.isEmpty) {
      return vm.aUneSuite
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  vm.passes
                      ? "Vous n'avez pas encore de réservation passée."
                      : "Vous n'avez aucune réservation à venir.",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            );
    }

    return RefreshIndicator(
      onRefresh: vm.charger,
      child: NotificationListener<ScrollNotification>(
        // page suivante quand on arrive pres du bas de la liste
        onNotification: (notification) {
          if (notification.metrics.extentAfter < 300) vm.chargerSuite();
          return false;
        },
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: reservations.length + (vm.aUneSuite ? 1 : 0),
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == reservations.length) {
              // bas de la liste visible (liste courte comprise) : page
              // suivante, sauf apres un echec (on attend un defilement)
              if (!vm.erreurSuite) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => vm.chargerSuite(),
                );
              }
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            final reservation = reservations[index];
            return CarteReservation(
              reservation: reservation,
              // A2 : detail de la reservation, d'ou on peut l'annuler
              onTap: () => context.push(
                AppRoutes.reservationDe(reservation.idReservation),
                extra: reservation,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// « Rechercher un trajet » : le formulaire de recherche est sur l'accueil.
class _BoutonRechercher extends StatelessWidget {
  const _BoutonRechercher();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: () => context.go(AppRoutes.home),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary),
          minimumSize: const Size.fromHeight(48),
        ),
        child: const Text('Rechercher un trajet'),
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

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.schedule,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      dateCourte(trajet.dateHeureDepart, DateTime.now()),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  BadgeReservation(reservation: reservation),
                ],
              ),
              const SizedBox(height: 10),
              Semantics(
                label: 'De ${trajet.depart} à ${trajet.arrivee}',
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Etape(texte: trajet.depart, couleur: AppColors.primary),
                    const SizedBox(height: 4),
                    _Etape(
                      texte: trajet.arrivee,
                      couleur: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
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
            ],
          ),
        ),
      ),
    );
  }
}

/// Point de couleur et lieu, en gras (départ vert, arrivée gris).
class _Etape extends StatelessWidget {
  const _Etape({required this.texte, required this.couleur});

  final String texte;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texte,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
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
