import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/adresse.dart';
import '../models/heure.dart';
import '../models/trajet_trouve.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/onboarding_view_model.dart';
import '../view_models/publier_trajet_view_model.dart' show ModeHeure;
import '../view_models/recherche_trajets_view_model.dart';
import '../widgets/champ_adresse.dart';
import '../widgets/choix_date_heure.dart';
import 'onboarding/connexion_requise_sheet.dart';

/// Rechercher un trajet (US14, scénario 3.5.14, TS32), connecté ou non.
///
/// Mêmes étapes et même rendu que la publication (l'écran Publier fait foi),
/// sans le « Étape n/5 ». Puis les résultats, page par page (maquettes 52 à
/// 54), ou le message A1 s'il n'y en a aucun.
class RechercheTrajetsScreen extends StatefulWidget {
  const RechercheTrajetsScreen({super.key});

  @override
  State<RechercheTrajetsScreen> createState() => _RechercheTrajetsScreenState();
}

class _RechercheTrajetsScreenState extends State<RechercheTrajetsScreen> {
  void _retour() {
    if (!context.read<RechercheTrajetsViewModel>().retour()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RechercheTrajetsViewModel>();

    // message temporaire (ex. page suivante impossible) : jamais de bandeau
    final message = vm.prendreMessage();
    if (message != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) AppSnackBar.erreur(context, message);
      });
    }

    return PopScope(
      // le bouton retour du téléphone revient à l'étape précédente
      canPop: false,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) _retour();
      },
      child: Scaffold(
        appBar: AppBar(
          // bouton rond, comme sur l'écran Publier
          leading: IconButton(
            tooltip: 'Retour',
            onPressed: _retour,
            icon: const CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.background,
              child: Icon(
                Icons.chevron_left,
                size: 22,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          automaticallyImplyLeading: false,
          title: vm.etape == EtapeRecherche.resultats
              ? _TitreResultats(vm: vm)
              : Text(switch (vm.etape) {
                  EtapeRecherche.depart => 'Départ',
                  EtapeRecherche.destination => 'Destination',
                  EtapeRecherche.date => 'Date',
                  _ => 'Heure',
                }),
        ),
        body: SafeArea(
          child: switch (vm.etape) {
            EtapeRecherche.depart => _EtapeAdresse(
              key: const ValueKey('depart'),
              champ: RechercheTrajetsViewModel.champDepart,
              adresse: vm.depart,
              onChoisir: vm.choisirDepart,
              bouton: 'Définir ce départ',
            ),
            EtapeRecherche.destination => _EtapeAdresse(
              key: const ValueKey('arrivee'),
              champ: RechercheTrajetsViewModel.champArrivee,
              adresse: vm.arrivee,
              onChoisir: vm.choisirArrivee,
              bouton: 'Définir cette destination',
            ),
            EtapeRecherche.date => const _EtapeDate(),
            EtapeRecherche.heure => const _EtapeHeure(),
            EtapeRecherche.resultats => const _Resultats(),
          },
        ),
      ),
    );
  }
}

/// Valide l'étape ; ferme l'écran si elle avait été ouverte depuis l'accueil.
void _valider(BuildContext context) {
  if (context.read<RechercheTrajetsViewModel>().valider()) {
    Navigator.of(context).pop();
  }
}

/// « Campus Montaury » pour un campus, sinon la ville (« Bidart »).
String nomLieu(Adresse lieu) => lieu.estCampus ? lieu.libelle : lieu.ville;

const _jours = [
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
  'dimanche',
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

/// « Aujourd'hui », « Demain » ou « Lun. 21 déc. ».
String jourCourt(DateTime date, DateTime maintenant) {
  // en UTC pour que le changement d'heure ne fausse pas l'écart en jours
  final ecart = DateTime.utc(date.year, date.month, date.day)
      .difference(
        DateTime.utc(maintenant.year, maintenant.month, maintenant.day),
      )
      .inDays;
  if (ecart == 0) return "Aujourd'hui";
  if (ecart == 1) return 'Demain';
  final jour = _jours[date.weekday - 1];
  return '${jour[0].toUpperCase()}${jour.substring(1, 3)}. ${date.day} '
      '${_mois[date.month - 1].substring(0, 3)}.';
}

/// « le dimanche 11 octobre », pour les phrases.
String _jourLong(DateTime date) =>
    'le ${_jours[date.weekday - 1]} ${date.day} ${_mois[date.month - 1]}';

String _heure(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String _passagers(int n) => n > 1 ? '$n passagers' : '1 passager';

/// Contenu qui défile, bouton en bas de l'écran ou juste sous le contenu
/// (même mise en page que l'écran Publier).
class _Page extends StatelessWidget {
  const _Page({
    required this.enfants,
    required this.bouton,
    this.boutonSousLeContenu = false,
  });

  final List<Widget> enfants;
  final Widget bouton;
  final bool boutonSousLeContenu;

  @override
  Widget build(BuildContext context) {
    if (boutonSousLeContenu) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [...enfants, const SizedBox(height: 24), bouton],
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          // pas de ListView : le champ d'adresse perdrait sa saisie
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
          child: SizedBox(width: double.infinity, child: bouton),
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

/// Départ ou destination : ChampAdresse avec les campus suggérés.
class _EtapeAdresse extends StatelessWidget {
  const _EtapeAdresse({
    super.key,
    required this.champ,
    required this.adresse,
    required this.onChoisir,
    required this.bouton,
  });

  final String champ;
  final Adresse? adresse;
  final ValueChanged<Adresse?> onChoisir;
  final String bouton;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RechercheTrajetsViewModel>();
    return _Page(
      enfants: [
        ChampAdresse(
          initiale: adresse,
          erreur: vm.erreur(champ),
          onChanged: onChoisir,
        ),
      ],
      bouton: FilledButton(
        onPressed: () => _valider(context),
        child: Text(bouton),
      ),
    );
  }
}

class _EtapeDate extends StatelessWidget {
  const _EtapeDate();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RechercheTrajetsViewModel>();
    return _Page(
      boutonSousLeContenu: true,
      enfants: [
        Calendrier(
          selection: vm.date,
          premier: vm.premierJour,
          dernier: vm.dernierJour,
          onChoisir: vm.choisirDate,
        ),
        _TexteErreur(vm.erreur(RechercheTrajetsViewModel.champDate)),
      ],
      bouton: FilledButton(
        onPressed: () => _valider(context),
        child: const Text('Valider la date'),
      ),
    );
  }
}

/// Heure du cours (règle 2.4) : débuts de cours vers un campus, fins de
/// cours depuis un campus, sinon heure de départ libre.
class _EtapeHeure extends StatefulWidget {
  const _EtapeHeure();

  @override
  State<_EtapeHeure> createState() => _EtapeHeureState();
}

class _EtapeHeureState extends State<_EtapeHeure> {
  late bool _autre = () {
    final vm = context.read<RechercheTrajetsViewModel>();
    final heure = vm.heure;
    return vm.heuresFrequentes.isEmpty ||
        (heure != null && !vm.heuresFrequentes.contains(heure));
  }();

  @override
  void initState() {
    super.initState();
    // hors campus, pas d'heures proposées : la liste s'ouvre sur 08:00
    final vm = context.read<RechercheTrajetsViewModel>();
    if (vm.heuresFrequentes.isEmpty && vm.heure == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) vm.choisirHeure((heure: 8, minute: 0));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RechercheTrajetsViewModel>();
    final heure = vm.heure;
    final textTheme = Theme.of(context).textTheme;
    final titreSection = textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w600,
    );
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
      boutonSousLeContenu: true,
      enfants: [
        Text(
          question,
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        if (proposees != null) ...[
          Text(proposees, style: titreSection),
          const SizedBox(height: 12),
          HeuresProposees(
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
            child: CaseChoix(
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
          HeurePrecise(heure: heure, onChanged: vm.choisirHeure),
        ],
        _TexteErreur(vm.erreur(RechercheTrajetsViewModel.champHeure)),
      ],
      bouton: FilledButton(
        onPressed: () => _valider(context),
        child: const Text("Valider l'heure"),
      ),
    );
  }
}

/// « Bidart → Campus Montaury » puis « Demain • 1 passager ».
class _TitreResultats extends StatelessWidget {
  const _TitreResultats({required this.vm});

  final RechercheTrajetsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final depart = vm.depart;
    final arrivee = vm.arrivee;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (depart != null && arrivee != null)
          _Trajet(depart: nomLieu(depart), arrivee: nomLieu(arrivee)),
        Text(
          '${jourCourt(vm.date, DateTime.now())} • ${_passagers(vm.places)}',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.normal,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// « Bidart → Montaury », lu « De Bidart à Montaury ».
class _Trajet extends StatelessWidget {
  const _Trajet({required this.depart, required this.arrivee});

  final String depart;
  final String arrivee;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.bold);
    return Semantics(
      label: 'De $depart à $arrivee',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(depart, style: style, overflow: TextOverflow.ellipsis),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Icon(
              Icons.arrow_forward,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ),
          Flexible(
            child: Text(arrivee, style: style, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

class _Resultats extends StatelessWidget {
  const _Resultats();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RechercheTrajetsViewModel>();
    return switch (vm.etat) {
      EtatResultats.chargement => const _RechercheEnCours(),
      EtatResultats.erreur => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ErrorMessage(vm.erreurResultats ?? 'Une erreur est survenue.'),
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
      EtatResultats.succes when vm.resultats.isEmpty => const _AucunResultat(),
      EtatResultats.succes => const _Liste(),
    };
  }
}

/// Phrase « entre Bidart et Campus Montaury, demain vers 08:30 ».
String _entre(RechercheTrajetsViewModel vm) {
  final depart = vm.depart;
  final arrivee = vm.arrivee;
  if (depart == null || arrivee == null) return '';
  return 'entre ${nomLieu(depart)} et ${nomLieu(arrivee)}';
}

/// Maquette « recherche-en-cours ».
class _RechercheEnCours extends StatelessWidget {
  const _RechercheEnCours();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RechercheTrajetsViewModel>();
    final depart = vm.depart;
    final arrivee = vm.arrivee;
    final heure = vm.heure;
    final jour = jourCourt(vm.date, DateTime.now());
    final texte = heure == null ? null : texteHeure(heure);
    final resume = [jour, ?texte, _passagers(vm.places)].join(' • ');
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SizedBox(height: 48),
        if (depart != null && arrivee != null)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _Trajet(
                      depart: nomLieu(depart),
                      arrivee: nomLieu(arrivee),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    resume,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 32),
        const Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Recherche en cours',
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Recherche en cours…',
          textAlign: TextAlign.center,
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Nous cherchons les trajets à venir avec des places disponibles '
          '${_entre(vm)}, ${jour.toLowerCase()}'
          '${texte == null ? '' : ' vers $texte'}.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

/// A1 : aucun trajet (maquette « recherche-aucun-resultat »).
class _AucunResultat extends StatelessWidget {
  const _AucunResultat();

  static const titre = 'Aucun trajet ne correspond à votre recherche';

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RechercheTrajetsViewModel>();
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Aucun trajet disponible',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.background,
                    child: Icon(Icons.search, color: AppColors.textSecondary),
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
                  'Aucun trajet à venir avec des places disponibles '
                  '${_entre(vm)} ${_jourLong(vm.date)}. Essayez une autre date '
                  'ou un autre horaire.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: vm.modifierRecherche,
                  child: const Text('Modifier ma recherche'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Liste paginée des résultats (maquettes 52 à 54).
class _Liste extends StatelessWidget {
  const _Liste();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RechercheTrajetsViewModel>();
    final total = vm.total;
    return NotificationListener<ScrollNotification>(
      // page suivante quand on arrive près du bas de la liste
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 300) vm.chargerSuite();
        return false;
      },
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: vm.resultats.length + 1 + (vm.aUneSuite ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Text(
              total > 1 ? '$total trajets disponibles' : '1 trajet disponible',
              style: const TextStyle(color: AppColors.textSecondary),
            );
          }
          if (index > vm.resultats.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(),
              ),
            );
          }
          final trajet = vm.resultats[index - 1];
          return CarteTrajetTrouve(
            trajet: trajet,
            versUnCampus: vm.versUnCampus,
            onTap: () => _ouvrir(context, trajet),
          );
        },
      ),
    );
  }

  /// Connecté : détail du trajet. Non connecté : invitation à se connecter
  /// (A3), puis l'écran de connexion.
  static Future<void> _ouvrir(BuildContext context, TrajetTrouve trajet) async {
    final id = trajet.idTrajet;
    if (id != null) {
      await context.push(AppRoutes.trajetDe(id));
      return;
    }
    final seConnecter = await ConnexionRequiseSheet.afficher(context);
    if (!seConnecter || !context.mounted) return;
    await context.read<OnboardingViewModel>().terminer();
    if (!context.mounted) return;
    context.read<AuthViewModel>().effacerMessageDeconnexion();
    context.go(AppRoutes.login);
  }
}

/// Un trajet trouvé : heures, conducteur (connecté seulement) et places.
class CarteTrajetTrouve extends StatelessWidget {
  const CarteTrajetTrouve({
    super.key,
    required this.trajet,
    required this.versUnCampus,
    this.onTap,
  });

  final TrajetTrouve trajet;

  /// Vers un campus, l'heure d'arrivée passe en avant (« Arrivée 07:55 »).
  final bool versUnCampus;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final gras = textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold);
    const secondaire = TextStyle(color: AppColors.textSecondary, fontSize: 13);
    final depart = _heure(trajet.dateHeureDepart);
    final arrivee = _heure(trajet.dateHeureArrivee);
    final duree = trajet.dateHeureArrivee
        .difference(trajet.dateHeureDepart)
        .inMinutes;
    final conducteur = trajet.conducteur;
    final photo = conducteur?.photoUrl;
    final places = trajet.placesLibres;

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
              if (versUnCampus)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text('Arrivée $arrivee', style: gras),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'départ $depart ($duree min)',
                        style: secondaire,
                      ),
                    ),
                  ],
                )
              else
                Semantics(
                  label: 'Départ $depart, arrivée $arrivee, $duree minutes',
                  excludeSemantics: true,
                  child: Row(
                    children: [
                      Text(depart, style: gras),
                      const Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Divider(
                            color: AppColors.border,
                            thickness: 1.5,
                          ),
                        ),
                      ),
                      Text(arrivee, style: gras),
                      const SizedBox(width: 8),
                      Text('($duree min)', style: secondaire),
                    ],
                  ),
                ),
              const Divider(height: 24),
              Row(
                children: [
                  if (conducteur != null) ...[
                    Semantics(
                      label: 'Photo de ${conducteur.prenom}',
                      image: true,
                      child: ExcludeSemantics(
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primaryLight,
                          foregroundImage: photo == null
                              ? null
                              : NetworkImage(photo),
                          child: Text(
                            conducteur.initiale,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        conducteur.prenom,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ] else
                    const Expanded(
                      child: Text(
                        'Connectez-vous pour voir le conducteur',
                        style: secondaire,
                      ),
                    ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$places',
                        style: gras?.copyWith(color: AppColors.primary),
                      ),
                      Text(
                        places > 1 ? 'places dispo.' : 'place dispo.',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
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
