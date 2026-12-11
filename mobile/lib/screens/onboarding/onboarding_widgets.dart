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
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == pageCourante ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == pageCourante ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(3),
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
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.bold),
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
    this.ratio = 3 / 2,
  });

  final String asset;
  final String description;

  /// Rapport largeur / hauteur de l'image affichée.
  final double ratio;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: AspectRatio(
        aspectRatio: ratio,
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
          semanticLabel: description,
          // Décodage à la taille affichée : moins de mémoire (éco-conception).
          cacheWidth: 600,
        ),
      ),
    );
  }
}

/// Atout du service : icône, titre et courte précision (accueil 1 et 2).
class AtoutItem extends StatelessWidget {
  /// [carte] : affiché dans une carte (accueil 2) ou à plat (accueil 1).
  const AtoutItem({
    super.key,
    required this.icone,
    required this.titre,
    required this.precision,
    this.carte = false,
  });

  final IconData icone;
  final String titre;
  final String precision;
  final bool carte;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final contenu = MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, color: AppColors.primary, size: 24),
          const SizedBox(height: 6),
          Text(
            titre,
            textAlign: TextAlign.center,
            style: textTheme.titleSmall?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            precision,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );

    if (!carte) return contenu;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        child: contenu,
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
