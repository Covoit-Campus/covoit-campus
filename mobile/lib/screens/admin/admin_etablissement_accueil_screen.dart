import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../router/app_router.dart';
import '../../theme/app_colors.dart';
import '../../view_models/profil_view_model.dart';
import 'admin_widgets.dart';

/// Accueil de l'administrateur d'établissement
/// (maquette « admin-etablissement-accueil »).
class AdminEtablissementAccueilScreen extends StatelessWidget {
  const AdminEtablissementAccueilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Le nom arrive avec /me ; les menus restent utilisables sans lui.
    final universite = context.watch<ProfilViewModel>().profil?.universite;

    return AdminAccueilLayout(
      role: "Administrateur d'établissement",
      titre: universite ?? 'Votre établissement',
      children: const [
        _Section(
          titre: 'Mon université',
          lignes: [
            _Ligne(
              icone: Icons.school,
              titre: "Informations de l'université",
              precision: 'Nom, adresse, campus, domaine e-mail',
              route: AppRoutes.adminUniversite,
            ),
            _Ligne(
              icone: Icons.edit_outlined,
              titre: 'Modifier les informations',
              route: AppRoutes.adminModifierUniversite,
            ),
          ],
        ),
        SizedBox(height: 16),
        _Section(
          titre: 'Statistiques',
          lignes: [
            _Ligne(
              icone: Icons.tune,
              titre: 'Module analytique',
              precision: 'CO₂ économisé, trajets, taux de remplissage',
              route: AppRoutes.adminEtablissementAnalytique,
            ),
          ],
        ),
      ],
    );
  }
}

/// Titre en majuscules suivi d'une carte de lignes cliquables.
class _Section extends StatelessWidget {
  const _Section({required this.titre, required this.lignes});

  final String titre;
  final List<_Ligne> lignes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            titre.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (i, ligne) in lignes.indexed) ...[
                if (i > 0) const Divider(height: 1),
                ligne,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({
    required this.icone,
    required this.titre,
    this.precision,
    required this.route,
  });

  final IconData icone;
  final String titre;
  final String? precision;
  final String route;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: AdminIcone(icone),
      title: Text(titre, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: precision == null
          ? null
          : Text(
              precision!,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(route),
    );
  }
}
