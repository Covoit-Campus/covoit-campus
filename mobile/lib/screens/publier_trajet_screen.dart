import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/adresse.dart';
import '../models/itineraire.dart';
import '../models/vehicule.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../theme/app_theme.dart';
import '../view_models/publier_trajet_view_model.dart';
import '../widgets/carte_trajet.dart';
import '../widgets/champ_adresse.dart';
import '../widgets/formulaire.dart';
import 'detail_trajet_screen.dart' show heureMinute;
import 'mes_trajets_screen.dart';

/// Publier un trajet (US08, TS24), ouvert par l'onglet « Publier ».
///
/// Cinq étapes (maquettes 23 à 27), puis la vérification des adresses
/// (28), la validation par le conducteur (29) et la confirmation (30).
/// Les adresses se saisissent avec ChampAdresse (TS21) : adresses de l'IGN
/// ou campus.
class PublierTrajetScreen extends StatelessWidget {
  const PublierTrajetScreen({super.key, this.avecFondDeCarte = true});

  /// false seulement dans les tests : pas de téléchargement de tuiles.
  final bool avecFondDeCarte;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PublierTrajetViewModel>();

    if (vm.chargement != ChargementPublication.pret) {
      return Scaffold(
        appBar: AppBar(title: const Text('Publier un trajet')),
        body: vm.chargement == ChargementPublication.chargement
            ? const Center(child: CircularProgressIndicator())
            : _Erreur(
                message: vm.erreurChargement ?? 'Une erreur est survenue.',
                onReessayer: vm.charger,
              ),
      );
    }

    if (!vm.estConducteur) {
      return Scaffold(
        appBar: AppBar(title: const Text('Publier un trajet')),
        body: const _PasConducteur(),
      );
    }

    final etape = vm.etape;
    final avecRetour =
        etape != EtapePublication.depart && etape != EtapePublication.publie;

    return PopScope(
      // le bouton retour du téléphone revient à l'étape précédente
      canPop: !avecRetour,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) vm.retour();
      },
      child: Scaffold(
        appBar: etape == EtapePublication.publie
            ? null
            : AppBar(
                // bouton rond comme sur les pages de recherche
                leading: avecRetour
                    ? IconButton(
                        tooltip: 'Étape précédente',
                        onPressed: vm.retour,
                        icon: const CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.background,
                          child: Icon(
                            Icons.chevron_left,
                            size: 22,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      )
                    : null,
                automaticallyImplyLeading: false,
                title: _Titre(etape: etape, numero: vm.numeroEtape),
                actions: [
                  // A3 : abandonner la publication
                  TextButton(
                    onPressed: () => _annuler(context, vm),
                    child: const Text('Annuler'),
                  ),
                ],
              ),
        body: SafeArea(
          child: switch (etape) {
            EtapePublication.depart => _EtapeAdresse(
              key: ValueKey(('depart', vm.formulaire)),
              champ: PublierTrajetViewModel.champDepart,
              adresse: vm.depart,
              onChoisir: vm.choisirDepart,
              bouton: 'Définir ce départ',
              avecPoint: true,
            ),
            EtapePublication.destination => _EtapeAdresse(
              key: ValueKey(('arrivee', vm.formulaire)),
              champ: PublierTrajetViewModel.champArrivee,
              adresse: vm.arrivee,
              onChoisir: vm.choisirArrivee,
              bouton: 'Définir cette destination',
            ),
            EtapePublication.date => const _EtapeDate(),
            EtapePublication.heure => const _EtapeHeure(),
            EtapePublication.places => const _EtapePlaces(),
            EtapePublication.verification => _EtapeVerification(
              avecFondDeCarte: avecFondDeCarte,
            ),
            EtapePublication.recapitulatif => _Recapitulatif(
              avecFondDeCarte: avecFondDeCarte,
            ),
            EtapePublication.publie => const _TrajetPublie(),
          },
        ),
      ),
    );
  }

  Future<void> _annuler(BuildContext context, PublierTrajetViewModel vm) async {
    if (vm.aUneSaisie &&
        !await confirmerAbandon(
          context,
          titre: 'Abandonner la publication ?',
          message: 'Les informations saisies pour ce trajet seront perdues.',
        )) {
      return;
    }
    vm.recommencer();
  }
}

class _Titre extends StatelessWidget {
  const _Titre({required this.etape, required this.numero});

  final EtapePublication etape;
  final int? numero;

  @override
  Widget build(BuildContext context) {
    final titre = switch (etape) {
      EtapePublication.depart => 'Départ',
      EtapePublication.destination => 'Destination',
      EtapePublication.date => 'Date',
      EtapePublication.heure => 'Heure',
      EtapePublication.places => 'Passagers',
      EtapePublication.verification => 'Publication du trajet',
      _ => 'Récapitulatif',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (numero != null)
          Text(
            'Étape $numero/${PublierTrajetViewModel.nombreEtapes}',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        Text(titre),
      ],
    );
  }
}

/// Contenu qui défile, avec le bouton principal en bas de l'écran.
///
/// [basSousLeContenu] : bouton juste sous le contenu, comme sur les
/// maquettes date, heure et passagers (pages de recherche).
class _Page extends StatelessWidget {
  const _Page({
    required this.enfants,
    required this.bas,
    this.basSousLeContenu = false,
  });

  final List<Widget> enfants;
  final List<Widget> bas;
  final bool basSousLeContenu;

  @override
  Widget build(BuildContext context) {
    if (basSousLeContenu) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...enfants,
            const SizedBox(height: 24),
            for (final (i, bouton) in bas.indexed) ...[
              if (i > 0) const SizedBox(height: 12),
              bouton,
            ],
          ],
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          // Pas de ListView : un champ d'adresse sorti de l'écran serait
          // détruit et perdrait le texte en cours de saisie.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: enfants,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: bas,
          ),
        ),
      ],
    );
  }
}

/// Texte d'erreur sous un champ, lu par TalkBack.
class _TexteErreur extends StatelessWidget {
  const _TexteErreur(this.message);

  final String? message;

  @override
  Widget build(BuildContext context) {
    final texte = message;
    if (texte == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Semantics(
        liveRegion: true,
        child: Text(
          texte,
          style: const TextStyle(color: AppColors.error, fontSize: 13),
        ),
      ),
    );
  }
}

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

/// Membre sans véhicule : renvoyé vers « Devenir conducteur ».
class _PasConducteur extends StatelessWidget {
  const _PasConducteur();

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
              'Ajoutez votre véhicule pour publier un trajet.',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Pour proposer des places, il faut d'abord devenir conducteur.",
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () async {
                final vm = context.read<PublierTrajetViewModel>();
                final plaque = await context.push<String>(
                  AppRoutes.devenirConducteur,
                );
                if (plaque != null) await vm.charger();
              },
              icon: const Icon(Icons.directions_car),
              label: const Text('Devenir conducteur'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Étapes 1 et 2 (maquettes 23 et 24) : adresse de départ ou d'arrivée.
class _EtapeAdresse extends StatelessWidget {
  const _EtapeAdresse({
    super.key,
    required this.champ,
    required this.adresse,
    required this.onChoisir,
    required this.bouton,
    this.avecPoint = false,
  });

  final String champ;
  final Adresse? adresse;
  final ValueChanged<Adresse?> onChoisir;
  final String bouton;

  /// Étape 1 : points de rendez-vous facultatifs, sous le départ.
  final bool avecPoint;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PublierTrajetViewModel>();

    return _Page(
      enfants: [
        ChampAdresse(
          initiale: adresse,
          erreur: vm.erreur(champ),
          onChanged: onChoisir,
        ),
        if (avecPoint) ...[
          const SizedBox(height: 24),
          const _PointsRendezVous(),
        ],
      ],
      bas: [FilledButton(onPressed: vm.valider, child: Text(bouton))],
    );
  }
}

/// Points de rendez-vous (facultatifs) : des endroits sur la route du
/// conducteur où des passagers peuvent monter, en plus du départ.
class _PointsRendezVous extends StatelessWidget {
  const _PointsRendezVous();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PublierTrajetViewModel>();
    final points = vm.points;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LibelleChamp('Points de rendez-vous (facultatif)'),
        const Text(
          'Des endroits sur votre route où des passagers peuvent monter, en '
          'plus du départ. Chaque passager choisit le sien en réservant.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        for (final (i, point) in points.indexed)
          Padding(
            // chaque point garde son champ quand un autre est retire
            key: ObjectKey(point),
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ChampAdresse(
                    libelle: 'Point de rendez-vous ${i + 1}',
                    initiale: point.adresse,
                    erreur: vm.erreur(PublierTrajetViewModel.champPoint(i)),
                    onChanged: (adresse) => vm.changerPoint(point, adresse),
                  ),
                ),
                Padding(
                  // aligne sur le champ, sous son libelle
                  padding: const EdgeInsets.only(top: 22),
                  child: IconButton(
                    tooltip: 'Retirer le point de rendez-vous ${i + 1}',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => vm.retirerPoint(point),
                  ),
                ),
              ],
            ),
          ),
        _TexteErreur(vm.erreur(PublierTrajetViewModel.champPoints)),
        if (vm.peutAjouterPoint)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: vm.ajouterPoint,
              icon: const Icon(Icons.add),
              label: const Text('Ajouter un point de rendez-vous'),
            ),
          ),
      ],
    );
  }
}

/// Étape 3 (maquette 25) : calendrier du mois.
class _EtapeDate extends StatelessWidget {
  const _EtapeDate();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PublierTrajetViewModel>();
    return _Page(
      enfants: [
        _Calendrier(
          selection: vm.date,
          premier: vm.premierJour,
          dernier: vm.dernierJour,
          onChoisir: vm.choisirDate,
        ),
      ],
      basSousLeContenu: true,
      bas: [
        FilledButton(
          onPressed: vm.valider,
          child: const Text('Valider la date'),
        ),
      ],
    );
  }
}

const _nomsMois = [
  'Janvier',
  'Février',
  'Mars',
  'Avril',
  'Mai',
  'Juin',
  'Juillet',
  'Août',
  'Septembre',
  'Octobre',
  'Novembre',
  'Décembre',
];

class _Calendrier extends StatefulWidget {
  const _Calendrier({
    required this.selection,
    required this.premier,
    required this.dernier,
    required this.onChoisir,
  });

  final DateTime selection;
  final DateTime premier;
  final DateTime dernier;
  final ValueChanged<DateTime> onChoisir;

  @override
  State<_Calendrier> createState() => _CalendrierState();
}

class _CalendrierState extends State<_Calendrier> {
  late DateTime _affiche = DateTime(
    widget.selection.year,
    widget.selection.month,
  );

  bool get _moisPrecedentPossible =>
      _affiche.isAfter(DateTime(widget.premier.year, widget.premier.month));

  bool get _moisSuivantPossible =>
      _affiche.isBefore(DateTime(widget.dernier.year, widget.dernier.month));

  void _changerMois(int ecart) => setState(
    () => _affiche = DateTime(_affiche.year, _affiche.month + ecart),
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // lundi en premier : nombre de cases vides avant le 1er du mois
    final decalage = _affiche.weekday - 1;
    final nbJours = DateTime(_affiche.year, _affiche.month + 1, 0).day;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_nomsMois[_affiche.month - 1]} ${_affiche.year}',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_left),
              tooltip: 'Mois précédent',
              onPressed: _moisPrecedentPossible ? () => _changerMois(-1) : null,
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              tooltip: 'Mois suivant',
              onPressed: _moisSuivantPossible ? () => _changerMois(1) : null,
            ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final jour in const [
              'Lun',
              'Mar',
              'Mer',
              'Jeu',
              'Ven',
              'Sam',
              'Dim',
            ])
              Center(
                child: Text(
                  jour,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            for (var i = 0; i < decalage; i++) const SizedBox.shrink(),
            for (var numero = 1; numero <= nbJours; numero++)
              _Jour(
                date: DateTime(_affiche.year, _affiche.month, numero),
                selection: widget.selection,
                premier: widget.premier,
                dernier: widget.dernier,
                onChoisir: widget.onChoisir,
              ),
          ],
        ),
      ],
    );
  }
}

class _Jour extends StatelessWidget {
  const _Jour({
    required this.date,
    required this.selection,
    required this.premier,
    required this.dernier,
    required this.onChoisir,
  });

  final DateTime date;
  final DateTime selection;
  final DateTime premier;
  final DateTime dernier;
  final ValueChanged<DateTime> onChoisir;

  @override
  Widget build(BuildContext context) {
    final possible = !date.isBefore(premier) && !date.isAfter(dernier);
    final choisi = date == selection;
    final aujourdHui = date == premier;

    return Semantics(
      label: '${date.day} ${_nomsMois[date.month - 1]}',
      selected: choisi,
      button: possible,
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: possible ? () => onChoisir(date) : null,
        child: Container(
          margin: const EdgeInsets.all(4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: choisi
                ? AppColors.primary
                : aujourdHui
                ? AppColors.primaryLight
                : null,
          ),
          child: Text(
            '${date.day}',
            style: TextStyle(
              color: choisi
                  ? AppColors.white
                  : possible
                  ? AppColors.textPrimary
                  : AppColors.border,
              fontWeight: choisi ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

String _texteHeure(Heure heure) =>
    '${heure.heure.toString().padLeft(2, '0')}:'
    '${heure.minute.toString().padLeft(2, '0')}';

/// Étape 4 (maquettes 26) : heures de cours fréquentes ou autre heure.
class _EtapeHeure extends StatefulWidget {
  const _EtapeHeure();

  @override
  State<_EtapeHeure> createState() => _EtapeHeureState();
}

class _EtapeHeureState extends State<_EtapeHeure> {
  late bool _autre = () {
    final vm = context.read<PublierTrajetViewModel>();
    final heure = vm.heure;
    return vm.heuresFrequentes.isEmpty ||
        (heure != null && !vm.heuresFrequentes.contains(heure));
  }();

  @override
  void initState() {
    super.initState();
    // hors campus, pas d'heures proposees : la liste s'ouvre sur 08:00
    final vm = context.read<PublierTrajetViewModel>();
    if (vm.heuresFrequentes.isEmpty && vm.heure == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) vm.choisirHeure((heure: 8, minute: 0));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PublierTrajetViewModel>();
    final heure = vm.heure;
    final titreSection = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontWeight: FontWeight.w600);
    final (question, proposees) = switch (vm.modeHeure) {
      ModeHeure.arriveeCampus => (
        'À quelle heure voulez-vous arriver au campus ?',
        'Heures de début de cours',
      ),
      ModeHeure.departCampus => (
        'À quelle heure partez-vous du campus ?',
        'Heures de fin de cours',
      ),
      ModeHeure.depart => ('À quelle heure partez-vous ?', null),
    };

    return _Page(
      enfants: [
        Text(
          question,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        if (proposees != null) ...[
          Text(proposees, style: titreSection),
          const SizedBox(height: 12),
          _HeuresProposees(
            heures: vm.heuresFrequentes,
            choisie: _autre ? null : heure,
            onChoisir: (h) {
              setState(() => _autre = false);
              vm.choisirHeure(h);
            },
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: _Choix(
              texte: 'Autre heure…',
              choisi: _autre,
              onTap: () {
                setState(() => _autre = true);
                vm.choisirHeure(heure ?? (heure: 9, minute: 0));
              },
            ),
          ),
        ],
        if (_autre && heure != null) ...[
          const SizedBox(height: 20),
          if (proposees != null) ...[
            Text('Choisir une heure précise', style: titreSection),
            const SizedBox(height: 12),
          ],
          _HeurePrecise(heure: heure, onChanged: vm.choisirHeure),
        ],
        if (vm.modeHeure == ModeHeure.arriveeCampus) _DepartConseille(vm: vm),
        if (vm.modeHeure == ModeHeure.departCampus) _ArriveeEstimee(vm: vm),
        _TexteErreur(vm.erreur(PublierTrajetViewModel.champDate)),
      ],
      basSousLeContenu: true,
      bas: [
        FilledButton(
          onPressed: vm.valider,
          child: const Text("Valider l'heure"),
        ),
      ],
    );
  }
}

/// Grille des heures proposées (débuts ou fins de cours).
class _HeuresProposees extends StatelessWidget {
  const _HeuresProposees({
    required this.heures,
    required this.choisie,
    required this.onChoisir,
  });

  final List<Heure> heures;
  final Heure? choisie;
  final ValueChanged<Heure> onChoisir;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.4,
      children: [
        for (final h in heures)
          _Choix(
            texte: _texteHeure(h),
            choisi: h == choisie,
            onTap: () => onChoisir(h),
          ),
      ],
    );
  }
}

/// Heures et minutes au choix, dans deux listes déroulantes.
class _HeurePrecise extends StatelessWidget {
  const _HeurePrecise({required this.heure, required this.onChanged});

  final Heure heure;
  final ValueChanged<Heure> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ListeNombres(
          libelle: 'Heures',
          valeur: heure.heure,
          valeurs: [for (var h = 0; h < 24; h++) h],
          onChanged: (h) => onChanged((heure: h, minute: heure.minute)),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            ':',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
        ),
        _ListeNombres(
          libelle: 'Minutes',
          valeur: heure.minute,
          valeurs: [
            for (var m = 0; m < 60; m += 5) m,
            // minute déjà choisie hors des pas de 5 minutes
            if (heure.minute % 5 != 0) heure.minute,
          ],
          onChanged: (m) => onChanged((heure: heure.heure, minute: m)),
        ),
      ],
    );
  }
}

/// Vers un campus : départ calculé avec la durée du trajet et la marge pour
/// les bouchons, que le conducteur peut décaler par pas de 5 min.
class _DepartConseille extends StatelessWidget {
  const _DepartConseille({required this.vm});

  final PublierTrajetViewModel vm;

  @override
  Widget build(BuildContext context) {
    final depart = vm.dateHeureDepart;
    final conseille = vm.departConseille;
    final duree = vm.dureeMinutes;
    final marge = vm.marge;
    final String texte;
    if (vm.heure == null) {
      texte =
          "Choisissez l'heure de votre cours : l'appli calcule l'heure de "
          'départ.';
    } else if (conseille != null && duree != null && marge != null) {
      texte =
          'Départ conseillé à ${heureMinute(conseille)} : $duree min de '
          'trajet et $marge min de marge${_pointe(vm)}.';
    } else if (vm.dureeEnCours) {
      texte = 'Calcul de la durée du trajet…';
    } else {
      texte = 'Durée du trajet inconnue pour le moment.';
    }
    final ajustable = depart != null;

    return _Encadre(
      texte: texte,
      detail: ajustable ? _DepartChoisi(vm: vm) : null,
      bas: ajustable
          ? Row(
              // les boutons du theme prennent toute la largeur : on partage
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: vm.peutPartirPlusTot ? vm.partirPlusTot : null,
                    child: const Text('5 min plus tôt'),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: vm.peutPartirPlusTard ? vm.partirPlusTard : null,
                    child: const Text('5 min plus tard'),
                  ),
                ),
              ],
            )
          : null,
    );
  }
}

/// Vers un campus : le départ choisi avec les boutons et l'arrivée qui en
/// découle, sans et avec bouchons. Le départ conseillé, lui, ne bouge pas.
class _DepartChoisi extends StatelessWidget {
  const _DepartChoisi({required this.vm});

  final PublierTrajetViewModel vm;

  @override
  Widget build(BuildContext context) {
    final depart = vm.dateHeureDepart;
    final auPlusTot = vm.arriveeSansBouchons;
    final auPlusTard = vm.arriveeEstimee;
    final avanceMin = vm.minutesAvantCours(auPlusTard);
    final avanceMax = vm.minutesAvantCours(auPlusTot);
    if (depart == null ||
        auPlusTot == null ||
        auPlusTard == null ||
        avanceMin == null ||
        avanceMax == null) {
      return const SizedBox.shrink();
    }
    final retardPossible = avanceMin < 0;
    final String suite;
    if (retardPossible) {
      suite =
          '. Avec des bouchons, vous risquez d’arriver après le début du '
          'cours.';
    } else if (avanceMin == 0) {
      suite = ', à l’heure même avec des bouchons.';
    } else {
      suite = ', soit $avanceMin à $avanceMax min avant le cours.';
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        'Vous partez à ${heureMinute(depart)} : arrivée entre '
        '${heureMinute(auPlusTot)} et ${heureMinute(auPlusTard)}$suite',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: retardPossible ? AppColors.warning : AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Depuis un campus : arrivée estimée, bouchons compris.
class _ArriveeEstimee extends StatelessWidget {
  const _ArriveeEstimee({required this.vm});

  final PublierTrajetViewModel vm;

  @override
  Widget build(BuildContext context) {
    final arrivee = vm.arriveeEstimee;
    final duree = vm.dureeMinutes;
    final marge = vm.marge;
    if (vm.heure == null) return const SizedBox.shrink();
    final String texte;
    if (arrivee != null && duree != null && marge != null) {
      texte =
          'Arrivée estimée vers ${heureMinute(arrivee)} : $duree min de '
          'trajet et $marge min de marge${_pointe(vm)}.';
    } else if (vm.dureeEnCours) {
      texte = 'Calcul de la durée du trajet…';
    } else {
      return const SizedBox.shrink();
    }
    return _Encadre(texte: texte);
  }
}

String _pointe(PublierTrajetViewModel vm) =>
    vm.heureDePointe ? ' (heure de pointe)' : '';

/// Encadré vert d'information sous le choix de l'heure.
class _Encadre extends StatelessWidget {
  const _Encadre({required this.texte, this.detail, this.bas});

  final String texte;
  final Widget? detail;
  final Widget? bas;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.schedule, color: AppColors.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text(texte)),
                ],
              ),
              ?detail,
              ?bas,
            ],
          ),
        ),
      ),
    );
  }
}

/// Case à choisir (heure fréquente ou « Autre heure… »).
class _Choix extends StatelessWidget {
  const _Choix({
    required this.texte,
    required this.choisi,
    required this.onTap,
  });

  final String texte;
  final bool choisi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: choisi,
      button: true,
      child: Material(
        color: choisi ? AppColors.primaryLight : AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          side: BorderSide(
            color: choisi ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: onTap,
          child: Center(
            child: Text(
              texte,
              style: TextStyle(
                color: choisi ? AppColors.primary : AppColors.textPrimary,
                fontWeight: choisi ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Grande case avec une liste déroulante (heures ou minutes).
class _ListeNombres extends StatelessWidget {
  const _ListeNombres({
    required this.libelle,
    required this.valeur,
    required this.valeurs,
    required this.onChanged,
  });

  final String libelle;
  final int valeur;
  final List<int> valeurs;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.primary, width: 2),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: valeur,
          menuMaxHeight: 300,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
          items: [
            for (final v in valeurs)
              DropdownMenuItem(
                value: v,
                child: Text(
                  v.toString().padLeft(2, '0'),
                  semanticsLabel: '$v $libelle',
                ),
              ),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

String _nomVehicule(Vehicule v) =>
    '${v.marque} ${v.modele} (${v.plaqueImmatriculation})';

/// Étape 5 (maquette 27) : nombre de places et véhicule.
class _EtapePlaces extends StatelessWidget {
  const _EtapePlaces();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PublierTrajetViewModel>();
    final textTheme = Theme.of(context).textTheme;

    return _Page(
      enfants: [
        if (vm.vehicules.length > 1) ...[
          const LibelleChamp('Véhicule'),
          DropdownButtonFormField<String>(
            initialValue: vm.vehicule?.plaqueImmatriculation,
            isExpanded: true,
            decoration: InputDecoration(
              errorText: vm.erreur(PublierTrajetViewModel.champVehicule),
            ),
            items: [
              for (final v in vm.vehicules)
                DropdownMenuItem(
                  value: v.plaqueImmatriculation,
                  child: Text(_nomVehicule(v)),
                ),
            ],
            onChanged: (plaque) => vm.choisirVehicule(
              vm.vehicules.firstWhere((v) => v.plaqueImmatriculation == plaque),
            ),
          ),
          const SizedBox(height: 24),
        ],
        Text(
          'Combien de passagers êtes-vous prêt à prendre ?',
          textAlign: TextAlign.center,
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          "Un passager qui covoiture, c'est un véhicule de moins sur le "
          'parking.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              icon: const Icon(Icons.remove),
              tooltip: 'Une place de moins',
              onPressed: vm.places > 1 ? vm.retirerPlace : null,
            ),
            SizedBox(
              width: 72,
              child: Semantics(
                liveRegion: true,
                label: '${vm.places} place${vm.places > 1 ? 's' : ''}',
                excludeSemantics: true,
                child: Text(
                  '${vm.places}',
                  textAlign: TextAlign.center,
                  style: textTheme.displaySmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            IconButton.filled(
              icon: const Icon(Icons.add),
              tooltip: 'Une place de plus',
              onPressed: vm.places < vm.placesMax ? vm.ajouterPlace : null,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          vm.vehicules.length == 1 && vm.vehicule != null
              ? '${_nomVehicule(vm.vehicule!)} : ${vm.placesMax} '
                    'place${vm.placesMax > 1 ? 's' : ''} au plus.'
              : '${vm.placesMax} place${vm.placesMax > 1 ? 's' : ''} au plus '
                    'avec ce véhicule.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        _TexteErreur(vm.erreur(PublierTrajetViewModel.champPlaces)),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: const Row(
            children: [
              Icon(Icons.eco_outlined, color: AppColors.primary),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Nous conseillons de laisser la place du milieu arrière '
                  'libre pour plus de confort durant le trajet.',
                ),
              ),
            ],
          ),
        ),
      ],
      basSousLeContenu: true,
      bas: [FilledButton(onPressed: vm.valider, child: const Text('Valider'))],
    );
  }
}

/// Maquette 28 : adresses localisées, distance et durée avec OSRM.
class _EtapeVerification extends StatelessWidget {
  const _EtapeVerification({required this.avecFondDeCarte});

  final bool avecFondDeCarte;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PublierTrajetViewModel>();
    final itineraire = vm.itineraire;

    if (vm.calculEnCours) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Calcul de l’itinéraire…'),
          ],
        ),
      );
    }
    if (itineraire == null) {
      return _Erreur(
        message: vm.erreurCalcul ?? "L'itinéraire n'a pas pu être calculé.",
        onReessayer: vm.calculer,
      );
    }

    return _Page(
      enfants: [
        const Text(
          'Vérification et géolocalisation des adresses',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        CarteTrajet(
          depart: vm.depart!.position,
          arrivee: vm.arrivee!.position,
          pointsRendezVous: [for (final a in vm.adressesPoints) a.position],
          trace: itineraire.trace,
          hauteur: 260,
          avecFondDeCarte: avecFondDeCarte,
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _AdresseLocalisee(
                  icone: Icons.location_on_outlined,
                  couleur: AppColors.primary,
                  texte: '${vm.depart!.titre} (départ)',
                ),
                for (final (i, point) in vm.adressesPoints.indexed)
                  _AdresseLocalisee(
                    icone: Icons.place_outlined,
                    couleur: AppColors.primary,
                    texte:
                        '${point.titre} (point de rendez-vous '
                        '${i + 1})',
                  ),
                _AdresseLocalisee(
                  // même épingle que l'arrivée sur la carte
                  icone: Icons.location_on,
                  couleur: AppColors.textPrimary,
                  texte: '${vm.arrivee!.titre} (arrivée)',
                ),
                const SizedBox(height: 4),
                Text(
                  '${itineraire.distanceAffichee} • '
                  '${itineraire.dureeAffichee} estimées (OpenStreetMap)',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          vm.adressesPoints.isEmpty
              ? "Les adresses de départ et d'arrivée ont été localisées sur "
                    'la carte.'
              : "Les adresses de départ, de rendez-vous et d'arrivée ont été "
                    'localisées sur la carte.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ],
      bas: [
        FilledButton(
          onPressed: vm.voirRecapitulatif,
          child: const Text('Continuer'),
        ),
      ],
    );
  }
}

class _AdresseLocalisee extends StatelessWidget {
  const _AdresseLocalisee({
    required this.icone,
    required this.couleur,
    required this.texte,
  });

  final IconData icone;
  final Color couleur;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icone, color: couleur, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texte,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Localisé',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Maquette 29 : validation par le conducteur, ou refus (A5).
class _Recapitulatif extends StatelessWidget {
  const _Recapitulatif({required this.avecFondDeCarte});

  final bool avecFondDeCarte;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PublierTrajetViewModel>();
    final itineraire = vm.itineraire!;
    final refus = vm.refus;
    final erreurGenerale = vm.erreurGenerale;

    return _Page(
      enfants: [
        if (refus != null) ...[
          _Refus(message: refus),
          const SizedBox(height: 12),
        ],
        CarteTrajet(
          depart: vm.depart!.position,
          arrivee: vm.arrivee!.position,
          pointsRendezVous: [for (final a in vm.adressesPoints) a.position],
          trace: itineraire.trace,
          hauteur: 160,
          interactive: false,
          avecFondDeCarte: avecFondDeCarte,
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Trajet(depart: vm.depart!, arrivee: vm.arrivee!),
                _TexteErreur(vm.erreur(PublierTrajetViewModel.champDepart)),
                _TexteErreur(vm.erreur(PublierTrajetViewModel.champArrivee)),
                const Divider(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _Info(
                        libelle: 'Départ',
                        valeur: dateCourte(vm.dateHeureDepart!, DateTime.now()),
                        erreur: vm.erreur(PublierTrajetViewModel.champDate),
                      ),
                    ),
                    Expanded(
                      child: _Info(
                        libelle: 'Places',
                        valeur:
                            '${vm.places} place${vm.places > 1 ? 's' : ''} '
                            'dispo.',
                        erreur: vm.erreur(PublierTrajetViewModel.champPlaces),
                      ),
                    ),
                  ],
                ),
                if (vm.modeHeure == ModeHeure.arriveeCampus)
                  _Info(
                    libelle: 'Arrivée au campus visée',
                    valeur: heureMinute(vm.heureChoisie!),
                  ),
                _Info(
                  libelle: 'Points de rendez-vous',
                  valeur: _textePoints(vm, itineraire),
                  erreur: _erreurPoints(vm),
                ),
                _Info(
                  libelle: 'Véhicule',
                  valeur: _nomVehicule(vm.vehicule!),
                  erreur: vm.erreur(PublierTrajetViewModel.champVehicule),
                ),
                _Info(
                  libelle: 'Distance et durée',
                  valeur:
                      '${itineraire.distanceAffichee} • '
                      '${itineraire.dureeAffichee}',
                ),
              ],
            ),
          ),
        ),
        if (erreurGenerale != null) ...[
          const SizedBox(height: 12),
          ErrorMessage(erreurGenerale),
        ],
      ],
      bas: refus != null
          ? [
              FilledButton(
                onPressed: vm.modifierHeure,
                child: const Text("Modifier l'heure de départ"),
              ),
              OutlinedButton(
                onPressed: () => context.go(AppRoutes.trajets),
                child: const Text('Voir mes trajets'),
              ),
            ]
          : [
              FilledButton(
                onPressed: vm.envoiEnCours ? null : vm.publier,
                child: vm.envoiEnCours
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.white,
                          semanticsLabel: 'Publication en cours',
                        ),
                      )
                    : const Text('Publier le trajet'),
              ),
            ],
    );
  }
}

/// A5 : « Publication impossible » avec la raison donnée par le serveur.
class _Refus extends StatelessWidget {
  const _Refus({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.errorLight,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error, color: AppColors.error),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Publication impossible',
                    style: TextStyle(
                      color: AppColors.errorText,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(message),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Trajet extends StatelessWidget {
  const _Trajet({required this.depart, required this.arrivee});

  final Adresse depart;
  final Adresse arrivee;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'De ${depart.titre} à ${arrivee.titre}',
      excludeSemantics: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          Text(
            depart.titre,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const Icon(Icons.arrow_forward, size: 18),
          Text(
            arrivee.titre,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.libelle, required this.valeur, this.erreur});

  final String libelle;
  final String valeur;
  final String? erreur;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            libelle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 2),
          Text(valeur, style: const TextStyle(fontWeight: FontWeight.w600)),
          _TexteErreur(erreur),
        ],
      ),
    );
  }
}

/// Une ligne par point, avec l'heure de passage estimée :
/// « 1. Gare de Bayonne · 07:50 ». « Aucun » si les passagers montent tous
/// au départ.
String _textePoints(PublierTrajetViewModel vm, Itineraire itineraire) {
  final points = vm.adressesPoints;
  if (points.isEmpty) return 'Aucun, les passagers montent au départ';
  final depart = vm.dateHeureDepart!;
  final passages = itineraire.pointsRendezVous;
  String heure(int i) => heureMinute(
    depart.add(Duration(minutes: passages[i].minutesDepuisDepart)),
  );
  return [
    for (final (i, point) in points.indexed)
      i < passages.length
          ? '${i + 1}. ${point.titre} · ${heure(i)}'
          : '${i + 1}. ${point.titre}',
  ].join('\n');
}

/// Première erreur renvoyée par l'API sur un des points.
String? _erreurPoints(PublierTrajetViewModel vm) {
  for (var i = 0; i < vm.adressesPoints.length; i++) {
    final erreur = vm.erreur(PublierTrajetViewModel.champPoint(i));
    if (erreur != null) return erreur;
  }
  return vm.erreur(PublierTrajetViewModel.champPoints);
}

/// Maquette 30 : confirmation, puis la liste de ses trajets (maquette 32).
class _TrajetPublie extends StatelessWidget {
  const _TrajetPublie();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PublierTrajetViewModel>();
    final textTheme = Theme.of(context).textTheme;

    return _Page(
      enfants: [
        const SizedBox(height: 48),
        Center(
          child: Container(
            width: 120,
            height: 120,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, size: 56, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 24),
        Semantics(
          liveRegion: true,
          child: Text(
            'Trajet publié !',
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          "Votre trajet est visible par les étudiants de Covoit'Campus.",
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Trajet(depart: vm.depart!, arrivee: vm.arrivee!),
                const Divider(height: 24),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Horaires',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                    Text(
                      dateCourte(vm.dateHeureDepart!, DateTime.now()),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
      bas: [
        FilledButton(
          onPressed: () {
            final id = vm.idTrajetPublie!;
            vm.recommencer();
            context.go(AppRoutes.trajetsApresPublication(id));
          },
          child: const Text('Voir mes trajets'),
        ),
      ],
    );
  }
}
