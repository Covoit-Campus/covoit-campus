import 'package:shared_preferences/shared_preferences.dart';

/// Mémorise en local si la présentation du service a déjà été vue.
///
/// Simple préférence (pas une donnée sensible) : shared_preferences suffit.
class OnboardingStorage {
  /// Clé enregistrée sur le téléphone.
  static const cle = 'onboarding_vu';

  /// Vrai si l'utilisateur a déjà terminé ou passé la présentation.
  Future<bool> estVu() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(cle) ?? false;
  }

  /// Enregistre que la présentation a été vue.
  Future<void> marquerVu() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(cle, true);
  }
}
