import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/mon_trajet.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/mes_trajets_view_model.dart';
import '../widgets/liste_a_venir.dart';
import 'mes_reservations.dart';

/// Écran « Mes trajets » (US09, maquette 33), ouvert par l'onglet Trajets.
///
/// L'onglet « Conducteur » liste les trajets publiés par le membre.
/// L'onglet « Passager » liste ses réservations (US17, ListeReservations).
class MesTrajetsScreen extends StatefulWidget {
  const MesTrajetsScreen({
    super.key,
    this.vientDePublier = false,
    this.vientDAnnuler = false,
    this.vientDeReserver = false,
  });

  /// Vrai juste après la publication d'un trajet (TS24, maquette 32).
  final bool vientDePublier;

  /// Vrai juste après l'annulation d'un trajet (TS30, maquettes 39 et 40).
  final bool vientDAnnuler;

  /// Vrai juste après une demande de réservation (TS42) : l'onglet
  /// « Passager » s'ouvre en premier.
  final bool vientDeReserver;

  @override
  State<MesTrajetsScreen> createState() => _MesTrajetsScreenState();
}

class _MesTrajetsScreenState extends State<MesTrajetsScreen> {
  @override
  void initState() {
    super.initState();
    final message = widget.vientDePublier
        ? 'Votre trajet a bien été publié.'
        : widget.vientDAnnuler
        ? 'Votre trajet a bien été annulé. Il est dans « Passés ».'
        : null;
    if (message != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) AppSnackBar.succes(context, message);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.vientDeReserver ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mes trajets'),
          bottom: const TabBar(
            // la barre verte prend toute la largeur de l'onglet
            indicatorSize: TabBarIndicatorSize.tab,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Conducteur'),
              Tab(text: 'Passager'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_ListeConducteur(), ListeReservations()],
        ),
      ),
    );
  }
}

/// Onglet « Conducteur » : trajets publiés, « À venir » ou « Passés ». Même
/// écran que l'onglet « Passager », du point de vue du conducteur.
class _ListeConducteur extends StatelessWidget {
  const _ListeConducteur();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MesTrajetsViewModel>();

    return ListeAVenir<MonTrajet>(
      vm: vm,
      chargement: 'Chargement de vos trajets',
      aucun: const _AucunTrajet(),
      aucunAVenir: "Vous n'avez aucun trajet à venir.",
      aucunPasse: "Vous n'avez pas encore de trajet passé.",
      carte: (context, trajet) => CarteMonTrajet(
        trajet: trajet,
        // A2 : ouvre le detail du trajet (US15)
        onTap: () async {
          final modifie = await context.push<Object?>(
            AppRoutes.trajetDe(trajet.idTrajet),
            extra: trajet,
          );
          if (modifie == true && context.mounted) await vm.charger();
        },
      ),
    );
  }
}

/// A1 : le conducteur n'a publié aucun trajet.
class _AucunTrajet extends StatelessWidget {
  const _AucunTrajet();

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
              Icons.directions_car_outlined,
              size: 56,
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
            Text(
              "Vous n'avez publié aucun trajet.",
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Proposez un trajet pour partager vos places avec les autres '
              'membres.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => context.go(AppRoutes.publier),
              icon: const Icon(Icons.add),
              label: const Text('Publier un trajet'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Une carte de la liste, comme celle d'une réservation : date, statut,
/// trajet, passagers confirmés et places restantes.
class CarteMonTrajet extends StatelessWidget {
  const CarteMonTrajet({super.key, required this.trajet, this.onTap});

  final MonTrajet trajet;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final confirmes = _confirmes(trajet);
    final places = _places(trajet);

    return CarteAVenir(
      date: dateCourte(trajet.dateHeureDepart, DateTime.now()),
      badge: _Badge(trajet: trajet),
      depart: trajet.depart,
      arrivee: trajet.arrivee,
      onTap: onTap,
      bas: confirmes == null && places == null
          ? null
          : Row(
              children: [
                if (trajet.passagers.isNotEmpty) ...[
                  _Bulles(passagers: trajet.passagers),
                  const SizedBox(width: 8),
                ],
                Expanded(child: Text(confirmes ?? '')),
                if (places != null)
                  Text(
                    places,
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

/// Passagers confirmés, rien s'il n'y en a pas.
String? _confirmes(MonTrajet trajet) {
  return switch (trajet.nbPassagersConfirmes) {
    0 => null,
    1 => '1 passager confirmé',
    final n => '$n passagers confirmés',
  };
}

/// Places restantes d'un trajet publié qui n'est pas complet.
String? _places(MonTrajet trajet) =>
    trajet.statut != MonTrajet.statutPublie || trajet.complet
    ? null
    : trajet.placesLibres > 1
    ? '${trajet.placesLibres} places restantes'
    : '1 place restante';

/// Bulles des passagers confirmés, qui se chevauchent comme sur la maquette.
/// Purement indicatives : on ne peut pas les toucher.
class _Bulles extends StatelessWidget {
  const _Bulles({required this.passagers});

  final List<PassagerBulle> passagers;

  static const _taille = 28.0;
  static const _decalage = 18.0;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: _taille + _decalage * (passagers.length - 1),
        height: _taille,
        child: Stack(
          children: [
            for (final (i, passager) in passagers.indexed)
              Positioned(
                left: i * _decalage,
                child: Container(
                  // liseré blanc pour séparer les bulles
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: _taille / 2 - 2,
                    backgroundColor: AppColors.primaryLight,
                    foregroundImage: passager.photoUrl == null
                        ? null
                        : NetworkImage(passager.photoUrl!),
                    child: Text(
                      passager.initiale,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Badge de statut, couleurs de la maquette 33.
class _Badge extends StatelessWidget {
  const _Badge({required this.trajet});

  final MonTrajet trajet;

  @override
  Widget build(BuildContext context) {
    final (libelle, fond, texte) = switch (trajet.statut) {
      MonTrajet.statutAnnule => (
        'Annulé',
        AppColors.errorLight,
        AppColors.errorText,
      ),
      MonTrajet.statutTermine => (
        'Terminé',
        AppColors.border,
        AppColors.textSecondary,
      ),
      _ when trajet.complet => (
        'Complet',
        AppColors.warningLight,
        AppColors.warning,
      ),
      _ => ('Actif', AppColors.primaryLight, AppColors.primary),
    };

    return BadgeEtat(libelle: libelle, fond: fond, couleur: texte);
  }
}

const _jours = ['Lun.', 'Mar.', 'Mer.', 'Jeu.', 'Ven.', 'Sam.', 'Dim.'];

/// Date de la maquette 33 : « Aujourd'hui • 08:30 », « Demain • 08:30 »
/// ou « Ven. 9 • 08:15 ».
String dateCourte(DateTime date, DateTime maintenant) {
  // en UTC pour que le passage a l'heure d'ete ne fausse pas l'ecart en jours
  final jour = DateTime.utc(date.year, date.month, date.day);
  final aujourdHui = DateTime.utc(
    maintenant.year,
    maintenant.month,
    maintenant.day,
  );
  final ecart = jour.difference(aujourdHui).inDays;
  final heure =
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';

  final libelleJour = switch (ecart) {
    0 => "Aujourd'hui",
    1 => 'Demain',
    _ => '${_jours[date.weekday - 1]} ${date.day}',
  };
  return '$libelleJour • $heure';
}
