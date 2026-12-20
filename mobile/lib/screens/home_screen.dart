import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/heure.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_logo.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/recherche_trajets_view_model.dart';
import 'recherche_trajets_screen.dart' show jourCourt;

/// Accueil du membre connecté (maquette « accueil-connecte »).
///
/// Formulaire de recherche de trajet (TS32). « Vos derniers trajets » sera
/// ajouté avec sa propre TS.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prenom = context.watch<AuthViewModel>().utilisateur?.prenom;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.white,
        centerTitle: false,
        // Rétrécit si la police du téléphone est agrandie.
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: AppLogo(taille: 30),
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Semantics(
            header: true,
            child: Text(
              prenom == null ? 'Bonjour 👋' : 'Bonjour, $prenom 👋',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Où vas-tu aujourd'hui ?",
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          const _FormulaireRecherche(),
        ],
      ),
    );
  }
}

/// Formulaire de recherche (maquette « accueil-connecte ») : chaque champ
/// ouvre son étape, le nombre de places se choisit ici.
class _FormulaireRecherche extends StatelessWidget {
  const _FormulaireRecherche();

  /// Ouvre une étape seule : l'écran revient ici une fois validée.
  void _ouvrir(BuildContext context, EtapeRecherche etape) {
    context.read<RechercheTrajetsViewModel>().commencer(etape, seule: true);
    context.push(AppRoutes.recherche);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RechercheTrajetsViewModel>();
    final heure = vm.heure;
    final jour = jourCourt(vm.date, DateTime.now());

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Champ(
              libelle: 'Départ',
              icone: Icons.location_on_outlined,
              valeur: vm.depart?.libelle,
              onTap: () => _ouvrir(context, EtapeRecherche.depart),
            ),
            const SizedBox(height: 12),
            _Champ(
              libelle: 'Arrivée',
              icone: Icons.search,
              valeur: vm.arrivee?.libelle,
              onTap: () => _ouvrir(context, EtapeRecherche.destination),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  flex: 3,
                  child: _Champ(
                    // vers un campus, on choisit l'heure du cours (règle 2.4)
                    libelle: vm.versUnCampus
                        ? "Date et heure d'arrivée"
                        : 'Date et heure de départ',
                    icone: Icons.calendar_today_outlined,
                    valeur: heure == null
                        ? jour
                        : '$jour, ${texteHeure(heure)}',
                    onTap: () => _ouvrir(context, EtapeRecherche.date),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: _Champ(
                    libelle: 'Nb de places',
                    icone: Icons.person_outline,
                    valeur: vm.places > 1 ? '${vm.places} places' : '1 place',
                    onTap: () => _choisirPlaces(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                vm.lancer();
                context.push(AppRoutes.recherche);
              },
              child: const Text('Rechercher un trajet'),
            ),
          ],
        ),
      ),
    );
  }

  /// Nombre de places, dans une feuille en bas de l'écran.
  Future<void> _choisirPlaces(BuildContext context) {
    final vm = context.read<RechercheTrajetsViewModel>();
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.white,
      builder: (_) =>
          ChangeNotifierProvider.value(value: vm, child: const _ChoixPlaces()),
    );
  }
}

/// Libellé en majuscules au-dessus d'une case qui ouvre une étape.
class _Champ extends StatelessWidget {
  const _Champ({
    required this.libelle,
    required this.icone,
    required this.valeur,
    required this.onTap,
  });

  final String libelle;
  final IconData icone;

  /// Null tant que rien n'est choisi : l'aide « Adresse, ville ou campus ».
  final String? valeur;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texte = valeur;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            libelle.toUpperCase(),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          button: true,
          label: '$libelle : ${texte ?? 'à choisir'}',
          excludeSemantics: true,
          child: Material(
            color: AppColors.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Icon(icone, size: 20, color: AppColors.textSecondary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          texte ?? 'Adresse, ville ou campus',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: texte == null
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Moins / nombre / plus, puis « Valider ».
class _ChoixPlaces extends StatelessWidget {
  const _ChoixPlaces();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RechercheTrajetsViewModel>();
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Nombre de places',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.outlined(
                  tooltip: 'Une place de moins',
                  onPressed: vm.places > 1 ? vm.retirerPlace : null,
                  icon: const Icon(Icons.remove),
                ),
                SizedBox(
                  width: 64,
                  child: Text(
                    '${vm.places}',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Une place de plus',
                  onPressed: vm.places < RechercheTrajetsViewModel.placesMax
                      ? vm.ajouterPlace
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Valider'),
            ),
          ],
        ),
      ),
    );
  }
}
