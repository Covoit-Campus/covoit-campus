import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_colors.dart';
import '../view_models/auth_view_model.dart';

/// Bouton rouge « Se déconnecter » (TS11), commun à tous les écrans.
///
/// Demande confirmation puis ferme la session. Le router ramène ensuite
/// tout seul à l'accueil non identifié.
class BoutonDeconnexion extends StatefulWidget {
  const BoutonDeconnexion({super.key});

  @override
  State<BoutonDeconnexion> createState() => _BoutonDeconnexionState();
}

class _BoutonDeconnexionState extends State<BoutonDeconnexion> {
  bool _enCours = false;

  Future<void> _deconnecter() async {
    final auth = context.read<AuthViewModel>();
    final confirme = await DeconnexionSheet.afficher(context);
    if (!confirme || !mounted) return;

    setState(() => _enCours = true);
    await auth.logout();
    if (mounted) setState(() => _enCours = false);
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(backgroundColor: AppColors.error),
      onPressed: _enCours ? null : _deconnecter,
      icon: _enCours
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: 'Déconnexion en cours',
              ),
            )
          : const Icon(Icons.logout),
      label: const Text('Se déconnecter'),
    );
  }
}

/// Demande de confirmation avant la déconnexion.
class DeconnexionSheet extends StatelessWidget {
  const DeconnexionSheet({super.key});

  /// Renvoie vrai si l'utilisateur confirme, faux s'il annule ou ferme.
  static Future<bool> afficher(BuildContext context) async {
    final confirme = await showModalBottomSheet<bool>(
      context: context,
      // Par-dessus la barre d'onglets.
      useRootNavigator: true,
      showDragHandle: true,
      // Hauteur selon le contenu (grands textes d'accessibilité compris).
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      builder: (_) => const DeconnexionSheet(),
    );
    return confirme ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.errorLight,
                child: Icon(Icons.logout, color: AppColors.error),
              ),
            ),
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text(
                'Se déconnecter ?',
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Vous devrez saisir votre mot de passe pour vous reconnecter.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Se déconnecter'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border),
              ),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Annuler'),
            ),
          ],
        ),
      ),
    );
  }
}
