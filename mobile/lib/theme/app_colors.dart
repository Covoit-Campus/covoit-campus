import 'package:flutter/material.dart';

/// Palette Covoit'Campus (CGT V2, partie 11).
/// Ne jamais écrire une couleur en dur dans un écran : utiliser AppColors.
abstract final class AppColors {
  static const primary = Color(0xFF2C7A4B); // Vert principal
  static const primaryLight = Color(0xFFE6F5EE); // Vert clair
  static const background = Color(0xFFF8FAFC); // Fond
  static const textPrimary = Color(0xFF0F172A); // Texte principal
  static const textSecondary = Color(0xFF64748B); // Texte secondaire
  static const border = Color(0xFFE2E8F0); // Bordures
  static const error = Color(0xFFDC2626); // Erreur
  static const accent = Color(0xFFF59E0B); // Étoiles de note (maquettes)
  static const accentLight = Color(0xFFFEF3C7); // Badge « CO2 évité »
  static const white = Color(0xFFFFFFFF);
}
