import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../router/app_router.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_logo.dart';
import '../../theme/app_messages.dart';
import '../../view_models/auth_view_model.dart';
import '../../view_models/onboarding_view_model.dart';
import '../../view_models/recherche_trajets_view_model.dart';
import 'connexion_requise_sheet.dart';
import 'onboarding_pages.dart';
import 'onboarding_widgets.dart';

/// Présentation du service (US01) : carrousel de 4 écrans d'accueil,
/// bouton « Passer », points de pagination et bouton « Continuer ».
///
/// Toute la logique (page courante, indicateur « déjà vue ») est dans
/// [OnboardingViewModel] ; cet écran ne fait qu'afficher et naviguer.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _animation = Duration(milliseconds: 300);

  final _pageController = PageController();

  @override
  void initState() {
    super.initState();
    context.read<OnboardingViewModel>().demarrer();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// Fin de la présentation : direction l'écran de connexion
  /// (le router renvoie à l'accueil un membre déjà connecté).
  Future<void> _allerALaConnexion() async {
    await context.read<OnboardingViewModel>().terminer();
    if (mounted) _ouvrirConnexion();
  }

  /// Le message de déconnexion a été vu : il ne doit plus réapparaître.
  void _ouvrirConnexion() {
    context.read<AuthViewModel>().effacerMessageDeconnexion();
    context.go(AppRoutes.login);
  }

  Future<void> _continuer() async {
    final viewModel = context.read<OnboardingViewModel>();
    final termine = await viewModel.continuer();
    if (!mounted) return;
    if (termine) {
      _ouvrirConnexion();
    } else {
      await _pageController.animateToPage(
        viewModel.pageCourante,
        duration: _animation,
        curve: Curves.easeOut,
      );
    }
  }

  /// Formulaire de la page 3 : la vraie recherche, sans connexion (TS32).
  void _ouvrirRecherche() {
    context.read<RechercheTrajetsViewModel>().commencer(EtapeRecherche.depart);
    context.push(AppRoutes.recherche);
  }

  Future<void> _ouvrirTrajet() async {
    final seConnecter = await ConnexionRequiseSheet.afficher(context);
    if (seConnecter) await _allerALaConnexion();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OnboardingViewModel>();
    final message = context.watch<AuthViewModel>().messageDeconnexion;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Column(
          children: [
            // le bandeau part tout seul au bout de quelques secondes
            if (message != null)
              MessageTemporaire(
                key: ValueKey(message),
                onFin: () =>
                    context.read<AuthViewModel>().effacerMessageDeconnexion(),
                child: BandeauDeconnexion(message),
              ),
            // Toute la largeur : « Passer » à droite, logo centré.
            SizedBox(
              width: double.infinity,
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const AppLogo(taille: 24),
                  Positioned(
                    right: 8,
                    child: TextButton(
                      // Discret : absent de la maquette, demandé par la carte.
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: _allerALaConnexion,
                      child: const Text('Passer'),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: viewModel.changerPage,
                children: [
                  const AccueilObjectifPage(),
                  const AccueilPourquoiPage(),
                  AccueilDestinationPage(
                    onTrajet: _ouvrirTrajet,
                    onRechercher: _ouvrirRecherche,
                  ),
                  const AccueilPlacePage(),
                ],
              ),
            ),
            const SizedBox(height: 8),
            PaginationDots(
              nombre: OnboardingViewModel.nombrePages,
              pageCourante: viewModel.pageCourante,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: FilledButton(
                onPressed: _continuer,
                child: const Text('Continuer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
