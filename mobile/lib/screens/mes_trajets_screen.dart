import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/mon_trajet.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/mes_trajets_view_model.dart';

/// Écran « Mes trajets » (US09, maquette 33), ouvert par l'onglet Trajets.
///
/// L'onglet « Conducteur » liste les trajets publiés par le membre.
/// L'onglet « Passager » (ses réservations) arrive avec sa propre US.
class MesTrajetsScreen extends StatefulWidget {
  const MesTrajetsScreen({super.key, this.vientDePublier = false});

  /// Vrai juste après la publication d'un trajet (TS24, maquette 32).
  final bool vientDePublier;

  @override
  State<MesTrajetsScreen> createState() => _MesTrajetsScreenState();
}

class _MesTrajetsScreenState extends State<MesTrajetsScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.vientDePublier) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          AppSnackBar.succes(context, 'Votre trajet a bien été publié.');
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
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
          children: [
            _ListeConducteur(),
            Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Disponible dans une prochaine version.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Trajets publiés, avec chargement, erreur et liste vide (A1).
class _ListeConducteur extends StatelessWidget {
  const _ListeConducteur();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MesTrajetsViewModel>();

    return switch (vm.etat) {
      MesTrajetsEtat.chargement => const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Chargement de vos trajets',
        ),
      ),
      MesTrajetsEtat.erreur => Center(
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
      MesTrajetsEtat.succes when vm.trajets.isEmpty => const _AucunTrajet(),
      MesTrajetsEtat.succes => RefreshIndicator(
        onRefresh: vm.charger,
        child: NotificationListener<ScrollNotification>(
          // page suivante quand on arrive pres du bas de la liste
          onNotification: (notification) {
            if (notification.metrics.extentAfter < 300) vm.chargerSuite();
            return false;
          },
          child: ListView.separated(
            // marge du bas pour ne pas cacher la derniere carte sous le bouton +
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: vm.trajets.length + (vm.aUneSuite ? 1 : 0),
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == vm.trajets.length) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              final trajet = vm.trajets[index];
              return CarteMonTrajet(
                trajet: trajet,
                // A2 : ouvre le detail du trajet (US15)
                onTap: () async {
                  final modifie = await context.push<Object?>(
                    AppRoutes.trajetDe(trajet.idTrajet),
                    extra: trajet,
                  );
                  if (modifie == true && context.mounted) await vm.charger();
                },
              );
            },
          ),
        ),
      ),
    };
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

/// Une carte de la liste : statut, trajet, date, passagers et places restantes.
class CarteMonTrajet extends StatelessWidget {
  const CarteMonTrajet({super.key, required this.trajet, this.onTap});

  final MonTrajet trajet;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
              _Badge(trajet: trajet),
              const SizedBox(height: 8),
              Semantics(
                label: 'De ${trajet.depart} à ${trajet.arrivee}',
                excludeSemantics: true,
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    Text(
                      trajet.depart,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward,
                      size: 16,
                      color: AppColors.textPrimary,
                    ),
                    Text(
                      trajet.arrivee,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                dateCourte(trajet.dateHeureDepart, DateTime.now()),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              if (_pied(trajet) case final pied?) ...[
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        pied,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                    if (trajet.passagers.isNotEmpty)
                      _Bulles(passagers: trajet.passagers),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Bas de la carte : passagers confirmés et, pour un trajet publié, places
/// restantes. Rien pour un trajet annulé ou terminé sans passager.
String? _pied(MonTrajet trajet) {
  final confirmes = switch (trajet.nbPassagersConfirmes) {
    0 => null,
    1 => '1 passager confirmé',
    final n => '$n passagers confirmés',
  };
  final places = trajet.statut != MonTrajet.statutPublie || trajet.complet
      ? null
      : trajet.placesLibres > 1
      ? '${trajet.placesLibres} places restantes'
      : '1 place restante';

  final morceaux = [?confirmes, ?places];
  return morceaux.isEmpty ? null : morceaux.join(' • ');
}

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
