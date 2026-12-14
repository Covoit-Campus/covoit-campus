import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../router/app_router.dart';
import '../../theme/app_colors.dart';
import '../../view_models/auth_view_model.dart';
import '../../view_models/connexion_view_model.dart';
import 'connexion_choix_view.dart';
import 'connexion_etat_views.dart';

/// Écran de connexion (US02, route publique) : affiche la vue qui
/// correspond à l'état du [ConnexionViewModel].
class ConnexionScreen extends StatelessWidget {
  const ConnexionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ConnexionViewModel(context.read<AuthViewModel>()),
      child: const _ConnexionContenu(),
    );
  }
}

class _ConnexionContenu extends StatelessWidget {
  const _ConnexionContenu();

  /// Accueil public : la présentation du service.
  void _allerALAccueil(BuildContext context) =>
      context.go(AppRoutes.onboarding);

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ConnexionViewModel>();
    final surChoix =
        viewModel.etat == EtatConnexion.initial ||
        viewModel.etat == EtatConnexion.annule;
    final enCours =
        viewModel.etat == EtatConnexion.enCours ||
        viewModel.etat == EtatConnexion.succes;

    void retour() {
      if (!surChoix) {
        viewModel.revenirAuChoix();
      } else if (context.canPop()) {
        context.pop();
      } else {
        _allerALAccueil(context);
      }
    }

    return PopScope(
      // Le bouton retour d'Android revient d'abord au choix.
      canPop: surChoix,
      onPopInvokedWithResult: (dejaFerme, _) {
        if (!dejaFerme) viewModel.revenirAuChoix();
      },
      child: Scaffold(
        appBar: _BarreConnexion(
          titre: surChoix
              ? 'Se connecter'
              : enCours && viewModel.inscription
              ? 'Inscription'
              : 'Connexion',
          onRetour: retour,
        ),
        body: SafeArea(
          child: switch (viewModel.etat) {
            EtatConnexion.initial || EtatConnexion.annule => ConnexionChoixView(
              message: viewModel.message,
              onConnexion: viewModel.seConnecter,
              onInscription: viewModel.creerCompte,
            ),
            EtatConnexion.enCours || EtatConnexion.succes =>
              ConnexionEnCoursView(inscription: viewModel.inscription),
            EtatConnexion.accesRefuse => AccesRefuseView(
              message: viewModel.message ?? '',
              onAccueil: () => _allerALAccueil(context),
            ),
            EtatConnexion.indisponible => ConnexionIndisponibleView(
              message: viewModel.message ?? '',
              onReessayer: viewModel.reessayer,
              onAccueil: () => _allerALAccueil(context),
            ),
          },
        ),
      ),
    );
  }
}

/// En-tête blanc avec bouton retour rond et titre à gauche (maquettes US02).
class _BarreConnexion extends StatelessWidget implements PreferredSizeWidget {
  const _BarreConnexion({required this.titre, required this.onRetour});

  final String titre;
  final VoidCallback onRetour;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.white,
      centerTitle: false,
      titleSpacing: 4,
      shape: const Border(bottom: BorderSide(color: AppColors.border)),
      leading: IconButton(
        tooltip: 'Retour',
        onPressed: onRetour,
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
      title: Text(
        titre,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontSize: 17, fontWeight: FontWeight.bold),
      ),
    );
  }
}
