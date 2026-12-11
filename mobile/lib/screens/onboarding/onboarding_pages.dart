import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import 'onboarding_widgets.dart';

/// Dossier des illustrations de la présentation.
const _dossier = 'assets/images/onboarding';

/// Mise en page commune d'un écran d'accueil : contenu centré, défilable
/// sur les petits écrans.
class _PageOnboarding extends StatelessWidget {
  const _PageOnboarding({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// Paragraphe de présentation centré, en texte secondaire par défaut.
class _Paragraphe extends StatelessWidget {
  const _Paragraphe(this.texte, {this.couleur = AppColors.textSecondary});

  final String texte;

  /// Texte principal sur fond coloré (contraste WCAG d'au moins 4,5:1).
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Text(
      texte,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: couleur),
    );
  }
}

/// Accueil 1 : objectif du service et ses trois atouts.
class AccueilObjectifPage extends StatelessWidget {
  const AccueilObjectifPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _PageOnboarding(
      children: [
        TitreOnboarding(
          debut: 'Fini la galère de parking, ',
          enVert: 'partage ton trajet',
          fin: ' vers le campus.',
        ),
        SizedBox(height: 12),
        _Paragraphe(
          "Covoit'Campus met en relation les étudiants, enseignants et "
          'personnels des campus du Pays Basque qui font la même route. '
          'Conducteur, tu proposes tes places libres ; passager, tu '
          'réserves la tienne en quelques secondes.',
        ),
        SizedBox(height: 24),
        IllustrationOnboarding(
          asset: '$_dossier/accueil_1.webp',
          description:
              "Des étudiants partagent une voiture sur la route d'un campus",
        ),
        SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AtoutItem(
                icone: Icons.savings_outlined,
                titre: 'Gratuit',
                precision: 'Aucune commission',
              ),
            ),
            Expanded(
              child: AtoutItem(
                icone: Icons.verified_user_outlined,
                titre: 'Vérifié',
                precision: 'Compte universitaire',
              ),
            ),
            Expanded(
              child: AtoutItem(
                icone: Icons.place_outlined,
                titre: 'Pays Basque',
                precision: 'Tous les campus',
              ),
            ),
          ],
        ),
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
        TitreOnboarding(
          debut: "Pourquoi choisir Covoit'",
          enVert: 'Campus',
          fin: ' ?',
        ),
        SizedBox(height: 24),
        IllustrationOnboarding(
          asset: '$_dossier/accueil_2.webp',
          description: 'Une voiture de covoiturage en route vers le campus',
        ),
        SizedBox(height: 24),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AtoutItem(
                  carte: true,
                  icone: Icons.euro_outlined,
                  titre: 'Économique',
                  precision: 'Frais de route partagés',
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: AtoutItem(
                  carte: true,
                  icone: Icons.eco_outlined,
                  titre: 'Écologique',
                  precision: 'Moins de voitures, moins de CO₂',
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: AtoutItem(
                  carte: true,
                  icone: Icons.forum_outlined,
                  titre: 'Convivial',
                  precision: 'Rencontrez votre communauté',
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 16),
        _Paragraphe(
          'Le service est réservé à la communauté universitaire : chaque '
          'membre s’inscrit avec son adresse e-mail universitaire.',
        ),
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
    required this.critair,
    required this.places,
  });

  final String depart;
  final String arrivee;
  final String horaire;
  final String conducteur;
  final String note;
  final int critair;
  final int places;
}

/// Accueil 3 : fonctionnement (recherche d'un trajet), avec un aperçu non
/// fonctionnel du formulaire et deux exemples de trajets.
class AccueilDestinationPage extends StatelessWidget {
  /// [onTrajet] : appelé quand on touche un exemple de trajet.
  const AccueilDestinationPage({super.key, required this.onTrajet});

  final VoidCallback onTrajet;

  /// Exemples affichés sous le formulaire.
  static const trajets = [
    TrajetExemple(
      depart: 'Anglet',
      arrivee: 'Montaury',
      horaire: 'Demain · 08:15',
      conducteur: 'Lucas M.',
      note: '4,8',
      critair: 1,
      places: 2,
    ),
    TrajetExemple(
      depart: 'IUT de Bayonne',
      arrivee: 'Biarritz',
      horaire: 'Mar. 15 · 17:30',
      conducteur: 'Sophie G.',
      note: '4,9',
      critair: 2,
      places: 4,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return _PageOnboarding(
      children: [
        const TitreOnboarding(debut: 'Choisissez votre destination !'),
        const SizedBox(height: 8),
        const _Paragraphe(
          'Indiquez votre point de départ, votre campus et votre date : '
          'les trajets proposés par les membres s’affichent.',
        ),
        const SizedBox(height: 16),
        const _ApercuFormulaire(),
        const SizedBox(height: 16),
        for (final trajet in trajets) ...[
          _CarteTrajet(trajet: trajet, onTap: onTrajet),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

/// Aperçu figé du formulaire de recherche (pas de saisie possible).
class _ApercuFormulaire extends StatelessWidget {
  const _ApercuFormulaire();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Aperçu du formulaire de recherche : départ, campus d’arrivée, '
          'date et nombre de places',
      excludeSemantics: true,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _ChampFige(
                libelle: 'Départ',
                icone: Icons.my_location,
                valeur: 'Bidart, Pyrénées-Atlantiques',
              ),
              const SizedBox(height: 8),
              const _ChampFige(
                libelle: 'Arrivée',
                icone: Icons.school_outlined,
                valeur: 'Campus Montaury',
              ),
              const SizedBox(height: 8),
              Row(
                children: const [
                  Expanded(
                    child: _ChampFige(
                      icone: Icons.calendar_today_outlined,
                      valeur: 'Demain',
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: _ChampFige(
                      icone: Icons.person_outline,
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
  const _ChampFige({this.libelle, required this.icone, required this.valeur});

  final String? libelle;
  final IconData icone;
  final String valeur;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (libelle != null) ...[
          Text(
            libelle!,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(icone, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  valeur,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ],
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
    final places = trajet.places > 1 ? 'places' : 'place';

    return Semantics(
      button: true,
      label:
          'Trajet ${trajet.depart} vers ${trajet.arrivee}, ${trajet.horaire}, '
          'conduit par ${trajet.conducteur}, ${trajet.places} $places '
          'disponibles',
      hint: 'Ouvre la demande de connexion',
      excludeSemantics: true,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            // Zone cliquable d'au moins 48 dp (Accessibility Scanner).
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${trajet.depart} → ${trajet.arrivee}',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          trajet.horaire,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Wrap : passe à la ligne sur les petits écrans.
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AvatarInitiales(trajet.conducteur, taille: 24),
                                const SizedBox(width: 6),
                                Text(
                                  trajet.conducteur,
                                  style: textTheme.bodySmall,
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.star_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                Text(trajet.note, style: textTheme.bodySmall),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                "Crit'Air ${trajet.critair}",
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        '${trajet.places}',
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '$places\ndispo.',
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
      ),
    );
  }
}

/// Accueil 4 : gain de temps et règles d'utilisation de la communauté.
class AccueilReglesPage extends StatelessWidget {
  const AccueilReglesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _PageOnboarding(
      children: [
        const IllustrationOnboarding(
          asset: '$_dossier/accueil_4.webp',
          description: 'Des membres de la communauté se retrouvent au campus',
          // Plus basse : laisse la place aux règles de la communauté.
          ratio: 2,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TitreOnboarding(
                debut: 'Ne perdez plus une minute à ',
                enVert: 'chercher une place.',
              ),
              const SizedBox(height: 8),
              const _Paragraphe(
                'Arrivez directement au campus : plus besoin de tourner pour '
                'se garer, et un trajet partagé en plus.',
                couleur: AppColors.textPrimary,
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  'Les règles de la communauté',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const _Regle(
                icone: Icons.alternate_email,
                texte:
                    'Inscription avec votre e-mail universitaire uniquement.',
              ),
              const _Regle(
                icone: Icons.schedule,
                texte: 'Soyez ponctuel et prévenez en cas d’annulation.',
              ),
              const _Regle(
                icone: Icons.handshake_outlined,
                texte: 'Respect et bienveillance envers chaque membre.',
              ),
              const _Regle(
                icone: Icons.money_off,
                texte:
                    'Aucun bénéfice : seuls les frais de route sont partagés.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Une règle d'utilisation (icône + texte).
class _Regle extends StatelessWidget {
  const _Regle({required this.icone, required this.texte});

  final IconData icone;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(texte, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
