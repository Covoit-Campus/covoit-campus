import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';

/// Barre d'onglets des écrans connectés (maquette
/// « navigation/barre-onglets »), affichée sous l'onglet ouvert.
class NavigationScreen extends StatelessWidget {
  const NavigationScreen({super.key, required this.shell});

  final StatefulNavigationShell shell;

  /// Même ordre que les branches du router.
  static const _onglets = [
    (icone: Icons.home_outlined, libelle: 'Accueil'),
    (icone: Icons.add_circle_outline, libelle: 'Publier'),
    (icone: Icons.directions_car_outlined, libelle: 'Trajets'),
    (icone: Icons.chat_bubble_outline, libelle: 'Messages'),
    (icone: Icons.person_outline, libelle: 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    final surAccueil = shell.currentIndex == 0;

    // Bouton retour d'Android : ramène à l'accueil avant de quitter l'appli.
    return PopScope(
      canPop: surAccueil,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.goBranch(0);
      },
      child: Scaffold(
        body: shell,
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            backgroundColor: AppColors.white,
            elevation: 0,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.textSecondary,
            selectedFontSize: 12,
            unselectedFontSize: 12,
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
            currentIndex: shell.currentIndex,
            // Toucher l'onglet déjà ouvert ramène à sa première page.
            onTap: (index) => shell.goBranch(
              index,
              initialLocation: index == shell.currentIndex,
            ),
            items: [
              for (final onglet in _onglets)
                BottomNavigationBarItem(
                  icon: Icon(onglet.icone),
                  label: onglet.libelle,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
