import 'package:flutter/foundation.dart';

import '../services/onboarding_storage.dart';

/// État de la présentation du service (US01) : page courante et
/// indicateur « déjà vue » utilisé par le router au premier lancement.
class OnboardingViewModel extends ChangeNotifier {
  /// Crée le ViewModel ; appeler [init] avant d'afficher l'application.
  OnboardingViewModel(this._storage);

  final OnboardingStorage _storage;

  /// Nombre d'écrans d'accueil dans le carrousel.
  static const nombrePages = 4;

  bool _vu = false;
  int _pageCourante = 0;

  /// Index (0 à [nombrePages] - 1) de l'écran affiché.
  int get pageCourante => _pageCourante;

  /// Vrai sur le dernier écran du carrousel.
  bool get estDernierePage => _pageCourante == nombrePages - 1;

  /// Vrai tant que la présentation n'a jamais été vue :
  /// le router l'affiche alors automatiquement.
  bool get doitAfficher => !_vu;

  /// Lit l'indicateur enregistré sur le téléphone.
  Future<void> init() async {
    _vu = await _storage.estVu();
  }

  /// Repart du premier écran (à chaque ouverture de la présentation).
  /// Ne notifie pas : appelé avant la première construction de l'écran.
  void demarrer() {
    _pageCourante = 0;
  }

  /// Met à jour la page courante (balayage du carrousel).
  void changerPage(int index) {
    final page = index.clamp(0, nombrePages - 1);
    if (page == _pageCourante) return;
    _pageCourante = page;
    notifyListeners();
  }

  /// Action du bouton « Continuer ».
  /// Renvoie vrai si la présentation est terminée (la vue redirige alors
  /// vers la connexion), sinon passe à l'écran suivant.
  Future<bool> continuer() async {
    if (estDernierePage) {
      await terminer();
      return true;
    }
    changerPage(_pageCourante + 1);
    return false;
  }

  /// Fin de la présentation (dernier écran, « Passer » ou connexion depuis
  /// la modale) : elle ne s'affichera plus automatiquement.
  Future<void> terminer() async {
    if (_vu) return;
    _vu = true;
    await _storage.marquerVu();
    notifyListeners();
  }
}
