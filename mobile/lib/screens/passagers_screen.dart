import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/mon_trajet.dart';
import '../models/passager.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/passagers_view_model.dart';

/// Écran « Passagers » d'un trajet, pour son conducteur (maquette 121).
///
/// Le bouton « Contacter » de la maquette est masqué tant que la messagerie
/// n'existe pas (A2, V2). La note du passager viendra avec la notation.
class PassagersScreen extends StatelessWidget {
  const PassagersScreen({super.key, this.trajet});

  /// Trajet affiché en en-tête. Null si l'écran est ouvert sans lui.
  final MonTrajet? trajet;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PassagersViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Passagers')),
      body: switch (vm.etat) {
        PassagersEtat.chargement => const Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Chargement des passagers',
          ),
        ),
        PassagersEtat.erreur => _Erreur(
          message: vm.messageErreur ?? 'Une erreur est survenue.',
          onReessayer: vm.reessayer,
        ),
        PassagersEtat.succes => _Liste(passagers: vm.passagers, trajet: trajet),
      },
    );
  }
}

/// « 08:15 »
String _heure(DateTime date) {
  final h = date.hour.toString().padLeft(2, '0');
  final m = date.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

/// État d'erreur avec « Réessayer ».
class _Erreur extends StatelessWidget {
  const _Erreur({required this.message, required this.onReessayer});

  final String message;
  final VoidCallback onReessayer;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ErrorMessage(message),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onReessayer,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}

/// En-tête, titre « Passagers confirmés (n) » et cartes ; message si vide.
class _Liste extends StatelessWidget {
  const _Liste({required this.passagers, this.trajet});

  final List<Passager> passagers;
  final MonTrajet? trajet;

  @override
  Widget build(BuildContext context) {
    final trajet = this.trajet;
    final enTete = trajet == null ? null : _EnTeteTrajet(trajet: trajet);

    if (passagers.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (enTete != null)
            Padding(padding: const EdgeInsets.all(16), child: enTete),
          const Expanded(child: _AucunPassager()),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (enTete != null) ...[enTete, const SizedBox(height: 24)],
        Text(
          'Passagers confirmés (${passagers.length})',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        for (final passager in passagers) ...[
          _CartePassager(passager: passager),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/// « Votre trajet de demain · 08:15 » puis « Bidart → Campus Montaury ».
class _EnTeteTrajet extends StatelessWidget {
  const _EnTeteTrajet({required this.trajet});

  final MonTrajet trajet;

  /// « d'aujourd'hui », « de demain » ou « du 20/12 ».
  static String _jour(DateTime date) {
    final maintenant = DateTime.now();
    // En UTC pour éviter les journées de 23 h au changement d'heure.
    final ecart = DateTime.utc(date.year, date.month, date.day)
        .difference(
          DateTime.utc(maintenant.year, maintenant.month, maintenant.day),
        )
        .inDays;
    if (ecart == 0) return "d'aujourd'hui";
    if (ecart == 1) return 'de demain';
    final j = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return 'du $j/$m';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final gras = textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold);
    final date = trajet.dateHeureDepart;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Votre trajet ${_jour(date)} · ${_heure(date)}',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Semantics(
              label: 'De ${trajet.depart} à ${trajet.arrivee}',
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        trajet.depart,
                        style: gras,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        trajet.arrivee,
                        style: gras,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aucun passager accepté (A1).
class _AucunPassager extends StatelessWidget {
  const _AucunPassager();

  static const titre = "Aucun passager pour l'instant";

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 32,
              backgroundColor: AppColors.primaryLight,
              child: Icon(
                Icons.group_outlined,
                size: 32,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              titre,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Les passagers dont vous acceptez la demande apparaîtront ici.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Photo, « Sophie G. », point de rendez-vous et places d'un passager.
class _CartePassager extends StatelessWidget {
  const _CartePassager({required this.passager});

  final Passager passager;

  /// « Sophie G. » : prénom et initiale du nom, comme sur la maquette.
  String get _nomCourt {
    final nom = passager.nom.trim();
    return nom.isEmpty
        ? passager.prenom
        : '${passager.prenom} ${nom[0].toUpperCase()}.';
  }

  /// Où monte le passager : « Monte à Gare de Biarritz · 08:10 » (point de
  /// rendez-vous choisi en réservant) ou « Monte au départ ».
  String get _rendezVous {
    final point = passager.point;
    if (point == null) return 'Monte au départ';
    final heure = point.heurePassage;
    return heure == null
        ? 'Monte à ${point.adresse}'
        : 'Monte à ${point.adresse} · ${_heure(heure)}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final secondaire = textTheme.bodySmall?.copyWith(
      color: AppColors.textSecondary,
    );
    final photo = passager.photoUrl;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Semantics(
              label: 'Photo de ${passager.prenom}',
              image: true,
              child: ExcludeSemantics(
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.primaryLight,
                  foregroundImage: photo == null ? null : NetworkImage(photo),
                  child: Text(
                    passager.initiales,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _nomCourt,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _rendezVous,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: secondaire,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(passager.placesAffichees, style: secondaire),
          ],
        ),
      ),
    );
  }
}
