import 'package:flutter/material.dart';

/// Palette Covoit'Campus (CGT V2, partie 11).
/// Ne jamais écrire une couleur en dur dans un écran : utiliser AppColors.
abstract final class AppColors {
  static const primary = Color(0xFF2C7A4B); // Vert principal
  static const primaryLight = Color(0xFFE6F5EE); // Vert clair
  static const primaryOnDark = Color(0xFF86EFAC); // Vert sur fond sombre
  static const background = Color(0xFFF8FAFC); // Fond
  static const textPrimary = Color(0xFF0F172A); // Texte principal
  static const textSecondary = Color(0xFF64748B); // Texte secondaire
  static const border = Color(0xFFE2E8F0); // Bordures
  static const error = Color(0xFFDC2626); // Erreur
  static const errorText = Color(0xFFB91C1C); // Texte d'erreur
  static const errorLight = Color(0xFFFEE2E2); // Fond de l'icône d'erreur
  static const warning = Color(0xFFC2410C); // Avertissement
  static const warningLight = Color(0xFFFFEDD5); // Fond d'avertissement
  static const info = Color(0xFF1D4ED8); // Encart d'information
  static const infoLight = Color(0xFFDBEAFE); // Fond d'information
  static const accent = Color(0xFFF59E0B); // Étoiles de note (maquettes)
  static const accentLight = Color(0xFFFEF3C7); // Badge « CO2 évité »
  static const white = Color(0xFFFFFFFF);
}
