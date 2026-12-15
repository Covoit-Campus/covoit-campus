import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../router/app_router.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import 'admin_widgets.dart';

/// Accueil de l'administrateur de l'application (maquette « admin-accueil »).
///
/// Les chiffres de la maquette (utilisateurs, universités, signalements)
/// seront affichés quand l'API les fournira.
class AdminAccueilScreen extends StatelessWidget {
  const AdminAccueilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AdminAccueilLayout(
      role: "Administrateur de l'application",
      titre: "Covoit'Campus • Tableau de bord",
      children: [
        _Rangee(
          _Tuile(
            icone: Icons.person_outline,
            titre: 'Utilisateurs',
            precision: 'Membres inscrits',
            route: AppRoutes.adminUtilisateurs,
          ),
          _Tuile(
            icone: Icons.school,
            titre: 'Universités',
            precision: 'Établissements partenaires',
            route: AppRoutes.adminUniversites,
          ),
        ),
        SizedBox(height: 12),
        _Rangee(
          _Tuile(
            icone: Icons.warning_amber_rounded,
            titre: 'Signalements',
            precision: 'Signalements reçus',
            route: AppRoutes.adminSignalements,
          ),
          _Tuile(
            icone: Icons.tune,
            titre: 'Module analytique',
            precision: 'CO₂, trajets, taux de remplissage',
            route: AppRoutes.adminAnalytique,
          ),
        ),
      ],
    );
  }
}

/// Deux tuiles côte à côte, de même hauteur.
class _Rangee extends StatelessWidget {
  const _Rangee(this.gauche, this.droite);

  final Widget gauche;
  final Widget droite;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: gauche),
          const SizedBox(width: 12),
          Expanded(child: droite),
        ],
      ),
    );
  }
}

class _Tuile extends StatelessWidget {
  const _Tuile({
    required this.icone,
    required this.titre,
    required this.precision,
    required this.route,
  });

  final IconData icone;
  final String titre;
  final String precision;
  final String route;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Card(
          margin: EdgeInsets.zero,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            onTap: () => context.push(route),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdminIcone(icone),
                  const SizedBox(height: 12),
                  Text(
                    titre,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    precision,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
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
