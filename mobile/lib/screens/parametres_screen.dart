import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../view_models/profil_view_model.dart';
import '../widgets/bouton_deconnexion.dart';

/// Écran Paramètres (TS11, maquette 10).
///
/// Seules les entrées de la V1 sont présentes : profil, véhicule,
/// présentation du service et déconnexion.
class ParametresScreen extends StatelessWidget {
  const ParametresScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres'), centerTitle: false),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _Entree(
                  icone: Icons.person_outline,
                  titre: 'Mon profil',
                  onTap: () => context.go(AppRoutes.profil),
                ),
                const Divider(height: 1),
                const _EntreeVehicule(),
                const Divider(height: 1),
                _Entree(
                  icone: Icons.explore_outlined,
                  titre: "Découvrir Covoit'Campus",
                  sousTitre: 'Revoir la présentation du service',
                  onTap: () => context.push(AppRoutes.onboarding),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const BoutonDeconnexion(),
        ],
      ),
    );
  }
}

/// « Mon véhicule », ou « Devenir conducteur » sans véhicule enregistré.
/// Un échec de chargement n'empêche pas d'utiliser le reste de l'écran.
class _EntreeVehicule extends StatelessWidget {
  const _EntreeVehicule();

  static const _icone = Icons.directions_car_outlined;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfilViewModel>();

    switch (vm.etat) {
      case ProfilEtat.chargement:
        return const _Entree(
          icone: _icone,
          titre: 'Mon véhicule',
          sousTitre: 'Chargement…',
        );
      case ProfilEtat.erreur:
        return _Entree(
          icone: _icone,
          titre: 'Mon véhicule',
          sousTitre: 'Chargement impossible. Touchez pour réessayer.',
          onTap: vm.reessayer,
        );
      case ProfilEtat.succes:
        final vehicule = vm.profil!.vehicules.firstOrNull;
        if (vehicule == null) {
          return _Entree(
            icone: _icone,
            titre: 'Devenir conducteur',
            sousTitre: 'Ajoutez un véhicule pour proposer des trajets',
            onTap: () => context.push(AppRoutes.devenirConducteur),
          );
        }
        return _Entree(
          icone: _icone,
          titre: 'Mon véhicule',
          sousTitre: vehicule.nomComplet,
          onTap: () => context.push(
            AppRoutes.vehiculeDe(vehicule.plaqueImmatriculation),
          ),
        );
    }
  }
}

/// Ligne du menu. Sans [onTap], elle est affichée mais ne réagit pas.
class _Entree extends StatelessWidget {
  const _Entree({
    required this.icone,
    required this.titre,
    this.sousTitre,
    this.onTap,
  });

  final IconData icone;
  final String titre;
  final String? sousTitre;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.background,
        child: Icon(icone, size: 20, color: AppColors.textPrimary),
      ),
      title: Text(titre, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: sousTitre == null ? null : Text(sousTitre!),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
