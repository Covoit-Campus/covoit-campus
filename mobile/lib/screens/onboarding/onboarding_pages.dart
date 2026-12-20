import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import 'onboarding_widgets.dart';

/// Dossier des illustrations de la présentation.
const _dossier = 'assets/images/onboarding';

/// Mise en page commune d'un écran d'accueil : les [Spacer] répartissent le
/// contenu sur toute la hauteur comme sur la maquette ; défilable si
/// l'écran est trop petit (ou le texte agrandi).
class _PageOnboarding extends StatelessWidget {
  const _PageOnboarding({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Accueil 1 : objectif du service et ses trois atouts.
class AccueilObjectifPage extends StatelessWidget {
  const AccueilObjectifPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _PageOnboarding(
      children: [
        const Spacer(),
        const TitreOnboarding(
          debut: 'Fini la galère de parking, ',
          enVert: 'partage ton trajet',
          fin: ' vers le campus.',
        ),
        const SizedBox(height: 12),
        Text(
          "Covoit'Campus met en relation étudiants, enseignants et "
          'personnels des campus du Pays Basque pour covoiturer au '
          'quotidien. Gratuit, réservé à la communauté universitaire, '
          'pensé pour réduire vos émissions de CO₂.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textSecondary),
        ),
        const Spacer(flex: 2),
        const IllustrationOnboarding(
          asset: '$_dossier/accueil_1.webp',
          description:
              'Trois étudiants dans une voiture verte de covoiturage, sur '
              'la route du campus.',
        ),
        const Spacer(flex: 2),
        // Largeur selon le texte, répartie comme sur la maquette.
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: AtoutTexte(
                titre: 'Gratuit',
                precision: 'Pour tout le monde',
              ),
            ),
            SizedBox(width: 8),
            Flexible(
              child: AtoutTexte(
                titre: 'Vérifié',
                precision: 'compte universitaire',
              ),
            ),
            SizedBox(width: 8),
            Flexible(
              child: AtoutTexte(
                titre: 'Pays Basque',
                precision: 'tous les campus',
              ),
            ),
          ],
        ),
        const Spacer(),
      ],
    );
  }
}

/// Accueil 2 : pourquoi choisir le service.
class AccueilPourquoiPage extends StatelessWidget {
  const AccueilPourquoiPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _PageOnboarding(
      children: [
        Spacer(flex: 2),
        TitreOnboarding(
          debut: "Pourquoi choisir Covoit'",
          enVert: 'Campus',
          fin: ' ?',
        ),
        SizedBox(height: 24),
        IllustrationOnboarding(
          asset: '$_dossier/accueil_2.webp',
          description:
              'Des étudiants montent dans une voiture de covoiturage. '
              'Par trajet partagé : 1,8 kg de CO₂ non émis, 210 litres '
              'd’eau économisés sur la production de carburant, soit environ '
              'un jour d’absorption de CO₂ par un arbre.',
        ),
        SizedBox(height: 32),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AtoutCarte(
                  icone: Icons.account_balance_wallet_outlined,
                  titre: 'Économique',
                  precision: 'Réduisez vos frais de route.',
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: AtoutCarte(
                  icone: Icons.eco_outlined,
                  titre: 'Écologique',
                  precision: 'Zéro trajet à vide, CO2 évité.',
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: AtoutCarte(
                  icone: Icons.chat_bubble_outline,
                  titre: 'Convivial',
                  precision: 'Rencontrez votre communauté.',
                ),
              ),
            ],
          ),
        ),
        Spacer(flex: 3),
      ],
    );
  }
}

/// Exemple de trajet affiché sur l'accueil 3 (données fictives).
class TrajetExemple {
  /// Trajet de démonstration, non relié à l'API.
  const TrajetExemple({
    required this.depart,
    required this.arrivee,
    required this.horaire,
    required this.conducteur,
    required this.note,
    required this.places,
  });

  final String depart;
  final String arrivee;
  final String horaire;
  final String conducteur;
  final String note;
  final int places;
}

/// Accueil 3 : fonctionnement (recherche d'un trajet), avec un aperçu non
/// fonctionnel du formulaire et deux exemples de trajets.
class AccueilDestinationPage extends StatelessWidget {
  /// [onTrajet] : appelé quand on touche un exemple de trajet.
  /// [onRechercher] : appelé quand on touche le formulaire (TS32).
  const AccueilDestinationPage({
    super.key,
    required this.onTrajet,
    this.onRechercher,
  });

  final VoidCallback onTrajet;
  final VoidCallback? onRechercher;

  /// Exemples affichés sous le formulaire.
  static const trajets = [
    TrajetExemple(
      depart: 'Anglet',
      arrivee: 'Montaury',
      horaire: 'Demain • 08:30',
      conducteur: 'Lucas M.',
      note: '4,9',
      places: 2,
    ),
    TrajetExemple(
      depart: 'IUT de Bayonne',
      arrivee: 'Biarritz',
      horaire: 'Ven. 9 • 17:15',
      conducteur: 'Sophie G.',
      note: '4,8',
      places: 4,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return _PageOnboarding(
      children: [
        const SizedBox(height: 8),
        const TitreOnboarding(debut: 'Choisissez votre destination !'),
        const Spacer(),
        _ApercuFormulaire(onTap: onRechercher),
        const Spacer(flex: 2),
        for (final trajet in trajets) ...[
          _CarteTrajet(trajet: trajet, onTap: onTrajet),
          const SizedBox(height: 8),
        ],
        const Spacer(),
      ],
    );
  }
}

/// Aperçu du formulaire de recherche : le toucher ouvre la vraie recherche
/// (TS32), sans être connecté.
class _ApercuFormulaire extends StatelessWidget {
  const _ApercuFormulaire({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelMedium
        ?.copyWith(fontWeight: FontWeight.w600);

    return Semantics(
      label:
          'Rechercher un trajet : départ, campus d’arrivée, '
          'date et nombre de places',
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppTheme.radius + 4),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Départ',
                style: labelStyle?.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: 8),
              const _ChampFige(
                icone: Icon(
                  Icons.location_on_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
                valeur: 'Bidart, Pyrénées-Atlantiques',
              ),
              const SizedBox(height: 12),
              Text(
                'Arrivée',
                style: labelStyle?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              _ChampFige(
                avecBordure: true,
                icone: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: AppColors.textSecondary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(
                    Icons.keyboard_double_arrow_right,
                    size: 14,
                    color: AppColors.white,
                  ),
                ),
                valeur: 'Campus Montaury',
              ),
              const SizedBox(height: 12),
              const Row(
                children: [
                  Expanded(
                    child: _ChampFige(
                      icone: Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      valeur: 'Demain',
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _ChampFige(
                      icone: Icon(
                        Icons.person_outline,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      valeur: '1 place',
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

/// Faux champ de saisie de l'aperçu.
class _ChampFige extends StatelessWidget {
  const _ChampFige({
    required this.icone,
    required this.valeur,
    this.avecBordure = false,
  });

  final Widget icone;
  final String valeur;
  final bool avecBordure;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: avecBordure ? Border.all(color: AppColors.border) : null,
      ),
      child: Row(
        children: [
          icone,
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              valeur,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte d'un exemple de trajet ; la toucher ouvre la modale de connexion.
class _CarteTrajet extends StatelessWidget {
  const _CarteTrajet({required this.trajet, required this.onTap});

  final TrajetExemple trajet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final villeStyle = textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.bold,
    );
    final infoStyle = textTheme.bodySmall?.copyWith(
      color: AppColors.textSecondary,
    );

    return Semantics(
      button: true,
      label:
          'Trajet ${trajet.depart} vers ${trajet.arrivee}, ${trajet.horaire}, '
          'conduit par ${trajet.conducteur}, ${trajet.places} places '
          'disponibles',
      hint: 'Ouvre la demande de connexion',
      excludeSemantics: true,
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Text(trajet.depart, style: villeStyle),
                          const Icon(
                            Icons.arrow_forward,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                          Text(trajet.arrivee, style: villeStyle),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.schedule,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(trajet.horaire, style: infoStyle),
                              ),
                            ],
                          ),
                          const _BadgeCo2(),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          AvatarInitiales(trajet.conducteur, taille: 24),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              trajet.conducteur,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            trajet.note,
                            style: textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  children: [
                    Text(
                      '${trajet.places}',
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'places\ndisponibles',
                      textAlign: TextAlign.center,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Badge « CO2 Évité » des cartes de trajet.
class _BadgeCo2 extends StatelessWidget {
  const _BadgeCo2();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.eco_outlined, size: 12, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            'CO2 Évité',
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

/// Accueil 4 : les 3 étapes du fonctionnement et le gain de temps.
class AccueilPlacePage extends StatelessWidget {
  const AccueilPlacePage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _PageOnboarding(
      children: [
        const Spacer(),
        const IllustrationOnboarding(
          asset: '$_dossier/accueil_4.webp',
          description:
              'Trois étapes : 1, créez votre profil avec votre mail '
              'universitaire ; 2, publiez ou recherchez un trajet ; '
              '3, confirmez et voyagez ensemble.',
        ),
        const Spacer(flex: 3),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(AppTheme.radius + 4),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Le vrai problème du quotidien',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  'Ne perdez plus une minute à chercher une place.',
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    fontSize: 19,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Un passager qui covoiture, c’est une voiture en moins sur le '
                'parking. Moins de voitures, c’est moins de temps à tourner '
                'en rond pour se garer.',
                textAlign: TextAlign.center,
                // Texte principal : le gris secondaire n'atteint pas le
                // contraste WCAG de 4,5:1 sur ce fond vert clair.
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const Spacer(flex: 2),
      ],
    );
  }
}
