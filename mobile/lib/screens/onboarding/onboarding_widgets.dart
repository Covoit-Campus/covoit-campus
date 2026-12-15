import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

/// Points de pagination du carrousel de présentation.
class PaginationDots extends StatelessWidget {
  /// [pageCourante] : index de l'écran affiché, sur [nombre] écrans.
  const PaginationDots({
    super.key,
    required this.nombre,
    required this.pageCourante,
  });

  final int nombre;
  final int pageCourante;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Page ${pageCourante + 1} sur $nombre',
      liveRegion: true,
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < nombre; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == pageCourante ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == pageCourante ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}

/// Titre d'écran dont une partie est mise en valeur en vert.
class TitreOnboarding extends StatelessWidget {
  /// Le titre affiché est [debut] + [enVert] + [fin].
  const TitreOnboarding({
    super.key,
    required this.debut,
    this.enVert = '',
    this.fin = '',
  });

  final String debut;
  final String enVert;
  final String fin;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text.rich(
        TextSpan(
          text: debut,
          children: [
            TextSpan(
              text: enVert,
              style: const TextStyle(color: AppColors.primary),
            ),
            TextSpan(text: fin),
          ],
        ),
        textAlign: TextAlign.center,
        // 18 sp comme sur la maquette (titleLarge = 22 sp, trop grand).
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontSize: 18, fontWeight: FontWeight.bold, height: 1.25),
      ),
    );
  }
}

/// Illustration d'un écran d'accueil, avec sa description pour
/// les lecteurs d'écran.
class IllustrationOnboarding extends StatelessWidget {
  /// [asset] : chemin de l'image ; [description] : texte alternatif.
  const IllustrationOnboarding({
    super.key,
    required this.asset,
    required this.description,
  });

  final String asset;
  final String description;

  @override
  Widget build(BuildContext context) {
    // Décodage à la largeur de l'écran (en pixels) : moins de mémoire
    // (éco-conception) sans flou sur le texte des illustrations.
    final largeurPixels =
        MediaQuery.sizeOf(context).width *
        MediaQuery.devicePixelRatioOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: AspectRatio(
        // Format des illustrations fournies (16:9) : rien n'est rogné.
        aspectRatio: 16 / 9,
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
          semanticLabel: description,
          cacheWidth: largeurPixels.round(),
        ),
      ),
    );
  }
}

/// Atout du service sur l'accueil 1 : titre vert et courte précision.
class AtoutTexte extends StatelessWidget {
  const AtoutTexte({super.key, required this.titre, required this.precision});

  final String titre;
  final String precision;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titre,
            style: textTheme.titleMedium?.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 2),
          Text(
            precision,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte d'un atout du service sur l'accueil 2 : icône, titre, précision.
class AtoutCarte extends StatelessWidget {
  const AtoutCarte({
    super.key,
    required this.icone,
    required this.titre,
    required this.precision,
  });

  final IconData icone;
  final String titre;
  final String precision;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.white,
              child: Icon(icone, size: 18, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),
            Text(
              titre,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              precision,
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Avatar d'un membre : ses initiales dans un cercle vert clair.
class AvatarInitiales extends StatelessWidget {
  /// [nom] : nom affiché (ex. « Lucas M. ») dont on tire les initiales.
  const AvatarInitiales(this.nom, {super.key, this.taille = 32});

  final String nom;
  final double taille;

  /// Initiales (2 lettres maximum) du nom donné.
  static String initiales(String nom) => nom
      .split(RegExp(r'\s+'))
      .where((mot) => mot.isNotEmpty)
      .take(2)
      .map((mot) => mot[0].toUpperCase())
      .join();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: taille / 2,
        backgroundColor: AppColors.primaryLight,
        child: Text(
          initiales(nom),
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
            fontSize: taille * 0.4,
          ),
        ),
      ),
    );
  }
}

/// Bandeau sombre affiché après une déconnexion (TS11, maquette
/// « accueil-deconnecte-message »). Lu à voix haute par TalkBack.
class BandeauDeconnexion extends StatelessWidget {
  const BandeauDeconnexion(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.textPrimary,
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.notifications_outlined,
              color: AppColors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: AppColors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
