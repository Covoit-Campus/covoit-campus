import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Mise en page commune : contenu centré, défilable si le texte est agrandi.
class _VueCentree extends StatelessWidget {
  const _VueCentree({
    required this.symbole,
    required this.titre,
    required this.message,
    this.boutons = const [],
  });

  final Widget symbole;
  final String titre;
  final String message;
  final List<Widget> boutons;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: symbole),
            const SizedBox(height: 20),
            Semantics(
              header: true,
              liveRegion: true,
              child: Text(
                titre,
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            for (final bouton in boutons) ...[
              const SizedBox(height: 16),
              bouton,
            ],
          ],
        ),
      ),
    );
  }
}

/// Icône dans un grand cercle de couleur claire.
class _IconeEtat extends StatelessWidget {
  const _IconeEtat(this.icone, {required this.couleur, required this.fond});

  final IconData icone;
  final Color couleur;
  final Color fond;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 36,
      backgroundColor: fond,
      child: Icon(icone, size: 34, color: couleur),
    );
  }
}

/// Bouton « Retour à l'accueil » : fond blanc, bordure grise.
class _BoutonAccueil extends StatelessWidget {
  const _BoutonAccueil({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.border),
      ),
      onPressed: onPressed,
      child: const Text("Retour à l'accueil"),
    );
  }
}

/// Attente pendant la connexion (maquette « connexion-en-cours ») ou la
/// création de compte.
class ConnexionEnCoursView extends StatelessWidget {
  const ConnexionEnCoursView({super.key, this.inscription = false});

  /// Vrai si l'utilisateur crée son compte : seuls les textes changent.
  final bool inscription;

  @override
  Widget build(BuildContext context) {
    return _VueCentree(
      symbole: const SizedBox.square(
        dimension: 64,
        child: CircularProgressIndicator(strokeWidth: 5),
      ),
      titre: inscription ? 'Inscription en cours…' : 'Connexion en cours…',
      message:
          'Vérification de votre ${inscription ? 'inscription' : 'connexion'} '
          'auprès de Keycloak et préparation de votre profil.',
    );
  }
}

/// Compte banni, suspendu ou non autorisé (maquette
/// « connexion-acces-refuse »).
class AccesRefuseView extends StatelessWidget {
  const AccesRefuseView({
    super.key,
    required this.message,
    required this.onAccueil,
  });

  final String message;
  final VoidCallback onAccueil;

  @override
  Widget build(BuildContext context) {
    return _VueCentree(
      symbole: const _IconeEtat(
        Icons.highlight_off,
        couleur: AppColors.error,
        fond: AppColors.errorLight,
      ),
      titre: 'Accès refusé',
      message: message,
      boutons: [_BoutonAccueil(onPressed: onAccueil)],
    );
  }
}

/// API ou Keycloak injoignable (maquette
/// « connexion-keycloak-indisponible »).
class ConnexionIndisponibleView extends StatelessWidget {
  const ConnexionIndisponibleView({
    super.key,
    required this.message,
    required this.onReessayer,
    required this.onAccueil,
  });

  final String message;
  final VoidCallback onReessayer;
  final VoidCallback onAccueil;

  @override
  Widget build(BuildContext context) {
    return _VueCentree(
      symbole: const _IconeEtat(
        Icons.warning_amber_rounded,
        couleur: AppColors.warning,
        fond: AppColors.warningLight,
      ),
      titre: 'Service de connexion indisponible',
      message: message,
      boutons: [
        FilledButton(onPressed: onReessayer, child: const Text('Réessayer')),
        _BoutonAccueil(onPressed: onAccueil),
      ],
    );
  }
}
