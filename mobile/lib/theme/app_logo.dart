import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Logo Covoit'Campus : pictogramme blanc sur carré vert, suivi
/// (optionnellement) du nom « Covoit'Campus ».
class AppLogo extends StatelessWidget {
  /// [taille] : côté du carré vert, en dp.
  /// [vertical] : nom sous le pictogramme (splash) ou à côté (en-tête).
  const AppLogo({
    super.key,
    this.taille = 32,
    this.vertical = false,
    this.avecNom = true,
  });

  /// Chemin du pictogramme (WebP blanc sur fond transparent).
  static const asset = 'assets/images/onboarding/logo.webp';

  final double taille;
  final bool vertical;
  final bool avecNom;

  @override
  Widget build(BuildContext context) {
    final pictogramme = Container(
      width: taille,
      height: taille,
      padding: EdgeInsets.all(taille * 0.16),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(taille * 0.22),
      ),
      child: Image.asset(asset, fit: BoxFit.contain),
    );

    final nom = Text.rich(
      TextSpan(
        text: "Covoit'",
        children: const [
          TextSpan(
            text: 'Campus',
            style: TextStyle(color: AppColors.primary),
          ),
        ],
      ),
      style: TextStyle(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.bold,
        fontSize: vertical ? taille * 0.38 : taille * 0.62,
      ),
    );

    // Un seul libellé lu par le lecteur d'écran pour tout le logo.
    return Semantics(
      label: "Logo Covoit'Campus",
      image: true,
      excludeSemantics: true,
      child: !avecNom
          ? pictogramme
          : Flex(
              direction: vertical ? Axis.vertical : Axis.horizontal,
              mainAxisSize: MainAxisSize.min,
              children: [
                pictogramme,
                SizedBox(width: taille * 0.25, height: taille * 0.25),
                nom,
              ],
            ),
    );
  }
}
