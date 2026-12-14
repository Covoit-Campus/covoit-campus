import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';
import 'auth_view_model.dart';

/// États de l'écran de connexion (US02).
enum EtatConnexion {
  initial,
  enCours,
  succes,
  accesRefuse,
  indisponible,
  annule,
}

/// Logique de l'écran de connexion : lance la connexion Keycloak et
/// traduit le résultat en état à afficher.
class ConnexionViewModel extends ChangeNotifier {
  ConnexionViewModel(this._auth);

  final AuthViewModel _auth;

  EtatConnexion _etat = EtatConnexion.initial;
  String? _message;

  /// Numéro de l'essai en cours : un essai abandonné est ignoré.
  int _essai = 0;

  EtatConnexion get etat => _etat;

  /// Texte à afficher avec l'état (refus, indisponibilité, essai à refaire).
  String? get message => _message;

  /// Ouvre la page de connexion Keycloak et attend le résultat.
  ///
  /// En cas de succès, [AuthViewModel] passe en connecté et le router
  /// affiche l'accueil du rôle.
  Future<void> seConnecter() async {
    if (_etat == EtatConnexion.enCours) return;
    final essai = ++_essai;
    _changer(EtatConnexion.enCours);

    try {
      await _auth.connecter(abandonnee: () => essai != _essai);
      if (essai == _essai) _changer(EtatConnexion.succes);
    } on ConnexionException catch (e) {
      if (essai != _essai) return;
      switch (e.echec) {
        case EchecConnexion.annulee:
          _changer(EtatConnexion.annule);
        case EchecConnexion.expiree || EchecConnexion.tropDeTentatives:
          _changer(EtatConnexion.initial, e.message);
        case EchecConnexion.accesRefuse:
          _changer(EtatConnexion.accesRefuse, e.message);
        case EchecConnexion.indisponible:
          _changer(EtatConnexion.indisponible, e.message);
      }
    }
  }

  /// Revient au choix « Se connecter / Créer un compte » et abandonne
  /// l'essai en cours s'il y en a un.
  void revenirAuChoix() {
    _essai++;
    _changer(EtatConnexion.initial);
  }

  void _changer(EtatConnexion etat, [String? message]) {
    _etat = etat;
    _message = message;
    notifyListeners();
  }

  @override
  void dispose() {
    // L'écran est fermé : le résultat d'un essai en cours sera ignoré.
    _essai++;
    super.dispose();
  }
}
