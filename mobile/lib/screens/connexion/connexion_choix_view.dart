import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_messages.dart';
import '../../theme/app_theme.dart';
import '../../view_models/auth_view_model.dart';

/// Choix « Se connecter / Créer un compte » (maquette « connexion-choix »).
///
/// Chaque ligne ouvre la page Keycloak correspondante.
class ConnexionChoixView extends StatelessWidget {
  /// [message] : raison pour laquelle il faut recommencer, s'il y en a une.
  const ConnexionChoixView({
    super.key,
    this.message,
    required this.onConnexion,
    required this.onInscription,
  });

  final String? message;
  final VoidCallback onConnexion;
  final VoidCallback onInscription;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Connectez-vous avec votre adresse e-mail universitaire. Pas encore '
          "de compte ? Créez-le en quelques secondes : l'inscription est "
          'réservée aux établissements partenaires.',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        if (message != null) ...[
          const SizedBox(height: 16),
          Semantics(liveRegion: true, child: ErrorMessage(message!)),
        ],
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            'VOTRE COMPTE',
            style: textTheme.labelMedium?.copyWith(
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
              _LigneChoix(
                titre: 'Se connecter',
                precision: 'Avec mon adresse e-mail universitaire',
                onTap: onConnexion,
              ),
              const Divider(height: 1),
              _LigneChoix(
                titre: 'Créer un compte',
                precision: "Première utilisation de Covoit'Campus",
                onTap: onInscription,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const _EncartSecurite(),
        if (kDebugMode) const _ConnexionDev(),
      ],
    );
  }
}

/// Une ligne cliquable de la carte « Votre compte ».
class _LigneChoix extends StatelessWidget {
  const _LigneChoix({
    required this.titre,
    required this.precision,
    required this.onTap,
  });

  final String titre;
  final String precision;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.background,
                  child: Icon(
                    Icons.school,
                    size: 18,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titre,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        precision,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Encart bleu : le mot de passe reste sur la page Keycloak.
class _EncartSecurite extends StatelessWidget {
  const _EncartSecurite();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.infoLight,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.shield_outlined, size: 18, color: AppColors.info),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Vous serez redirigé vers la page de connexion sécurisée de '
              "Covoit'Campus (Keycloak). Votre mot de passe n'est jamais "
              "transmis à l'application.",
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.info),
            ),
          ),
        ],
      ),
    );
  }
}

/// Connexion sans Keycloak, visible seulement en debug (backend local).
class _ConnexionDev extends StatelessWidget {
  const _ConnexionDev();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (auth.errorMessage != null) ErrorMessage(auth.errorMessage!),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: auth.isLoading ? null : auth.loginDev,
            child: const Text('Se connecter (mode dev)'),
          ),
        ],
      ),
    );
  }
}
