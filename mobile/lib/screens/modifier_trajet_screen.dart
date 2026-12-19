import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/itineraire.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../theme/app_theme.dart';
import '../view_models/modifier_trajet_view_model.dart';
import '../view_models/publier_trajet_view_model.dart'
    show PublierTrajetViewModel;
import '../widgets/carte_trajet.dart';
import '../widgets/champ_adresse.dart';
import '../widgets/formulaire.dart';
import 'detail_trajet_screen.dart' show dateLongue, heureMinute;

String _enPlaces(int n) => n > 1 ? '$n places' : '$n place';

/// Formulaire « Modifier le trajet » (TS28, maquette 35), pré-rempli.
/// Renvoie le trajet mis à jour, ou null si le conducteur renonce (A1).
class ModifierTrajetScreen extends StatelessWidget {
  const ModifierTrajetScreen({super.key, this.avecFondDeCarte = true});

  /// false seulement dans les tests : pas de téléchargement de tuiles.
  final bool avecFondDeCarte;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ModifierTrajetViewModel>();

    // A1 : quitter avec des modifications non enregistrées demande confirmation
    // (bouton Annuler, flèche retour ou geste retour d'Android).
    return PopScope<Object?>(
      canPop: !vm.aDesModifications || vm.trajetMisAJour != null,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || vm.envoiEnCours) return;
        final abandon = await confirmerAbandon(
          context,
          titre: 'Abandonner les modifications ?',
          message: 'Vos modifications ne seront pas enregistrées.',
        );
        if (abandon && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Modifier le trajet')),
        // Pas de ListView : un champ d'adresse sorti de l'écran serait détruit
        // et perdrait le texte en cours de saisie.
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              ChampAdresse(
                key: const Key('champ-depart'),
                libelle: 'Point de départ',
                initiale: vm.departInitial,
                erreur: vm.erreur(ModifierTrajetViewModel.champDepart),
                enabled: !vm.envoiEnCours,
                onChanged: vm.changerDepart,
              ),
              ChampAdresse(
                key: const Key('champ-arrivee'),
                libelle: 'Destination',
                initiale: vm.arriveeInitiale,
                erreur: vm.erreur(ModifierTrajetViewModel.champArrivee),
                enabled: !vm.envoiEnCours,
                onChanged: vm.changerArrivee,
              ),
              _DateEtHeure(vm: vm),
              _Places(vm: vm),
              _Vehicule(vm: vm),
              _PointsRendezVous(vm: vm),
              _Apercu(vm: vm, avecFondDeCarte: avecFondDeCarte),
              if (vm.trajetInitial.placesReservees > 0)
                _AvertissementPassagers(
                  places: vm.trajetInitial.placesReservees,
                ),
            ],
          ),
        ),
        bottomNavigationBar: _Boutons(vm: vm),
      ),
    );
  }
}

class _DateEtHeure extends StatelessWidget {
  const _DateEtHeure({required this.vm});

  final ModifierTrajetViewModel vm;

  Future<void> _choisirDate(BuildContext context) async {
    final maintenant = DateUtils.dateOnly(DateTime.now());
    final actuelle = DateUtils.dateOnly(vm.dateHeure);
    final dansUnAn = maintenant.add(const Duration(days: 365));
    final date = await showDatePicker(
      context: context,
      firstDate: maintenant,
      lastDate: actuelle.isAfter(dansUnAn) ? actuelle : dansUnAn,
      initialDate: actuelle.isBefore(maintenant) ? maintenant : actuelle,
    );
    if (date != null) vm.changerDate(date);
  }

  Future<void> _choisirHeure(BuildContext context) async {
    final heure = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(vm.dateHeure),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (heure != null) vm.changerHeure(heure.hour, heure.minute);
  }

  @override
  Widget build(BuildContext context) {
    final avant = vm.trajetInitial.dateHeureDepart;
    final actif = !vm.envoiEnCours;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        ChampSelection(
          libelle: 'Date',
          valeur: dateLongue(vm.dateHeure),
          icone: Icons.calendar_today_outlined,
          aide: vm.dateModifiee
              ? 'Modifié (auparavant ${dateLongue(avant).toLowerCase()})'
              : null,
          erreur: vm.erreur(ModifierTrajetViewModel.champDate),
          onTap: actif ? () => _choisirDate(context) : null,
        ),
        ChampSelection(
          libelle: 'Heure de départ',
          valeur: heureMinute(vm.dateHeure),
          icone: Icons.access_time,
          aide: vm.heureModifiee
              ? 'Modifié (auparavant ${heureMinute(avant)})'
              : null,
          erreur: vm.erreur(ModifierTrajetViewModel.champHeure),
          onTap: actif ? () => _choisirHeure(context) : null,
        ),
      ],
    );
  }
}

class _Places extends StatelessWidget {
  const _Places({required this.vm});

  final ModifierTrajetViewModel vm;

  @override
  Widget build(BuildContext context) {
    // La valeur actuelle reste proposée même si la voiture est plus petite.
    final max = vm.places > vm.placesMax ? vm.places : vm.placesMax;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LibelleChamp('Places disponibles'),
        DropdownButtonFormField<int>(
          // Changer de véhicule peut changer le nombre de places choisi.
          key: ValueKey('places-${vm.plaque}-$max'),
          initialValue: vm.places,
          items: [
            for (var n = 1; n <= max; n++)
              DropdownMenuItem(value: n, child: Text(_enPlaces(n))),
          ],
          onChanged: vm.envoiEnCours ? null : vm.changerPlaces,
          decoration: InputDecoration(
            helperText: vm.placesModifiees
                ? 'Modifié (auparavant '
                      '${_enPlaces(vm.trajetInitial.placesProposees)})'
                : null,
            errorText: vm.erreur(ModifierTrajetViewModel.champPlaces),
            errorMaxLines: 3,
          ),
        ),
      ],
    );
  }
}

class _Vehicule extends StatelessWidget {
  const _Vehicule({required this.vm});

  final ModifierTrajetViewModel vm;

  @override
  Widget build(BuildContext context) {
    final initial = vm.trajetInitial.voiture;
    final plaques = {
      // Le véhicule du trajet reste proposé, même sans la liste.
      initial.plaque: '${initial.marque} ${initial.modele}',
      for (final v in vm.vehicules) v.plaqueImmatriculation: v.nomComplet,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LibelleChamp('Véhicule'),
        DropdownButtonFormField<String?>(
          key: const Key('champ-vehicule'),
          initialValue: vm.plaque,
          isExpanded: true,
          items: [
            for (final MapEntry(key: plaque, value: nom) in plaques.entries)
              DropdownMenuItem(
                value: plaque,
                child: Text(
                  plaque == null ? nom : '$nom • $plaque',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: vm.envoiEnCours ? null : vm.changerVehicule,
          decoration: InputDecoration(
            errorText: vm.erreur(ModifierTrajetViewModel.champVehicule),
            errorMaxLines: 2,
          ),
        ),
        if (vm.erreurVehicules)
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Impossible de charger vos autres véhicules.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
              TextButton(
                onPressed: vm.chargerVehicules,
                child: const Text('Réessayer'),
              ),
            ],
          ),
      ],
    );
  }
}

class _PointsRendezVous extends StatelessWidget {
  const _PointsRendezVous({required this.vm});

  final ModifierTrajetViewModel vm;

  Future<void> _retirer(BuildContext context, PointSaisi point) async {
    // Un passager monte peut-être à ce point.
    if (point.id != null && vm.trajetInitial.placesReservees > 0) {
      final confirme = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Retirer ce point de rendez-vous ?'),
          content: const Text(
            'Si un passager devait monter ici, sa réservation restera sans '
            'point de rendez-vous.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Garder'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Retirer'),
            ),
          ],
        ),
      );
      if (confirme != true) return;
    }
    vm.retirerPoint(point);
  }

  @override
  Widget build(BuildContext context) {
    final points = vm.points;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final (i, point) in points.indexed)
          Row(
            // Chaque point garde son champ quand un autre est retiré.
            key: ObjectKey(point),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ChampAdresse(
                  libelle: points.length == 1
                      ? 'Point de rendez-vous'
                      : 'Point de rendez-vous ${i + 1}',
                  initiale: point.adresse,
                  erreur: vm.erreur(ModifierTrajetViewModel.champPoint(i)),
                  enabled: !vm.envoiEnCours,
                  onChanged: (adresse) => vm.changerPoint(point, adresse),
                ),
              ),
              Padding(
                // Aligné sur le champ, sous son libellé.
                padding: const EdgeInsets.only(top: 22),
                child: IconButton(
                  tooltip: 'Retirer le point de rendez-vous ${i + 1}',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: vm.envoiEnCours
                      ? null
                      : () => _retirer(context, point),
                ),
              ),
            ],
          ),
        // meme limite que l'API et que la publication
        if (points.length < PublierTrajetViewModel.pointsMax)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: vm.envoiEnCours ? null : vm.ajouterPoint,
              icon: const Icon(Icons.add),
              label: const Text('Ajouter un point de rendez-vous'),
            ),
          ),
      ],
    );
  }
}

/// Nouvel itinéraire, affiché seulement quand un lieu a changé.
class _Apercu extends StatelessWidget {
  const _Apercu({required this.vm, required this.avecFondDeCarte});

  final ModifierTrajetViewModel vm;
  final bool avecFondDeCarte;

  @override
  Widget build(BuildContext context) {
    final apercu = vm.apercu;
    final depart = vm.depart;
    final arrivee = vm.arrivee;

    final Widget contenu;
    if (vm.apercuEnCours) {
      contenu = const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: CircularProgressIndicator(
            semanticsLabel: "Calcul de l'itinéraire en cours",
          ),
        ),
      );
    } else if (vm.erreurApercu case final erreur?) {
      contenu = Column(
        children: [
          ErrorMessage(erreur),
          TextButton(
            onPressed: vm.calculerApercu,
            child: const Text('Réessayer'),
          ),
        ],
      );
    } else if (apercu != null && depart != null && arrivee != null) {
      contenu = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          CarteTrajet(
            // Nouvel itinéraire : la carte se recadre.
            key: ObjectKey(apercu),
            depart: depart.position,
            arrivee: arrivee.position,
            pointsRendezVous: vm.positionsPoints,
            trace: apercu.trace,
            hauteur: 180,
            // Figée : la page défile même en touchant la carte.
            interactive: false,
            avecFondDeCarte: avecFondDeCarte,
          ),
          Text(
            _resume(apercu),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      );
    } else {
      return const SizedBox.shrink();
    }

    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [const LibelleChamp('Nouvel itinéraire'), contenu],
      ),
    );
  }

  String _resume(Itineraire apercu) {
    final arrivee = vm.dateHeure.add(Duration(minutes: apercu.dureeMinutes));
    return '${apercu.distanceAffichee} • ${apercu.dureeAffichee} • '
        'arrivée à ${heureMinute(arrivee)}';
  }
}

/// La maquette annonce une notification : elle arrive au Sprint 3. En
/// attendant, le conducteur prévient lui-même ses passagers.
class _AvertissementPassagers extends StatelessWidget {
  const _AvertissementPassagers({required this.places});

  final int places;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber, color: AppColors.warning, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              places > 1
                  ? '$places places sont réservées sur ce trajet : pensez à '
                        'prévenir vos passagers de la modification.'
                  : '1 place est réservée sur ce trajet : pensez à prévenir '
                        'votre passager de la modification.',
              style: const TextStyle(color: AppColors.warning),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bas de l'écran, toujours visible : erreur générale et boutons.
class _Boutons extends StatelessWidget {
  const _Boutons({required this.vm});

  final ModifierTrajetViewModel vm;

  Future<void> _enregistrer(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final ok = await vm.enregistrer();
    if (ok && context.mounted) Navigator.of(context).pop(vm.trajetMisAJour);
  }

  @override
  Widget build(BuildContext context) {
    final erreur = vm.erreurGenerale;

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
            children: [
              if (erreur != null)
                Semantics(liveRegion: true, child: ErrorMessage(erreur)),
              FilledButton(
                onPressed: vm.envoiEnCours || !vm.aDesModifications
                    ? null
                    : () => _enregistrer(context),
                child: vm.envoiEnCours
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: 'Enregistrement en cours',
                        ),
                      )
                    : const Text('Enregistrer les modifications'),
              ),
              OutlinedButton(
                onPressed: vm.envoiEnCours
                    ? null
                    : () => Navigator.maybePop(context),
                child: const Text('Annuler'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
