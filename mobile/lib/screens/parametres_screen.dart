import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../widgets/bouton_deconnexion.dart';

/// Écran Paramètres (TS11, maquette « parametres-deconnexion »).
///
/// Seule différence avec la maquette : « Se déconnecter » est en rouge.
class ParametresScreen extends StatelessWidget {
  const ParametresScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.white,
        centerTitle: false,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        title: const Text(
          'Paramètres',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section(
            titre: 'Mon compte',
            entrees: [
              _Entree(
                icone: Icons.notifications_outlined,
                titre: 'Notifications',
                sousTitre: 'Trajets, réservations, messages',
                onTap: () => context.push(AppRoutes.notifications),
              ),
              _Entree(
                icone: Icons.lock_outline,
                titre: 'Confidentialité & sécurité',
                onTap: () => context.push(AppRoutes.confidentialite),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Section(
            titre: 'Sécurité & infos',
            entrees: [
              _Entree(
                icone: Icons.help_outline,
                titre: 'Aide & Support',
                onTap: () => context.push(AppRoutes.aide),
              ),
              _Entree(
                icone: Icons.delete_outline,
                titre: 'Suppression du compte',
                couleur: AppColors.errorText,
                onTap: () => context.push(AppRoutes.supprimerCompte),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const BoutonDeconnexion(),
        ],
      ),
    );
  }
}

/// Titre en majuscules, puis ses entrées dans une carte.
class _Section extends StatelessWidget {
  const _Section({required this.titre, required this.entrees});

  final String titre;
  final List<_Entree> entrees;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            titre.toUpperCase(),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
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
              for (final (i, entree) in entrees.indexed) ...[
                if (i > 0) const Divider(height: 1),
                entree,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Entree extends StatelessWidget {
  const _Entree({
    required this.icone,
    required this.titre,
    required this.onTap,
    this.sousTitre,
    this.couleur,
  });

  final IconData icone;
  final String titre;
  final String? sousTitre;
  final VoidCallback onTap;

  /// Couleur du titre (couleur du texte normal par défaut).
  final Color? couleur;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.background,
        child: Icon(icone, size: 20, color: AppColors.textPrimary),
      ),
      title: Text(
        titre,
        style: TextStyle(fontWeight: FontWeight.w600, color: couleur),
      ),
      subtitle: sousTitre == null ? null : Text(sousTitre!),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
