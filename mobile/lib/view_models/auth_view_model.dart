import 'package:flutter/foundation.dart';

import '../models/utilisateur.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';

enum AuthStatus { inconnu, connecte, deconnecte }

/// État d'authentification de l'application.
/// Utilisé par le router pour protéger les routes privées.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._authService, ApiClient apiClient) {
    // Gestion globale des 401 : n'importe quel appel API refusé déconnecte.
    apiClient.onUnauthorized = _setDeconnecte;
  }

  final AuthService _authService;

  AuthStatus _status = AuthStatus.inconnu;
  Utilisateur? _utilisateur;
  bool _isLoading = false;
  String? _errorMessage;

  AuthStatus get status => _status;
  Utilisateur? get utilisateur => _utilisateur;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get estConnecte => _status == AuthStatus.connecte;

  /// Au démarrage : reprend la session si un jeton valide est enregistré.
  Future<void> init() async {
    if (!await _authService.hasToken()) {
      _setDeconnecte();
      return;
    }
    try {
      _utilisateur = await _authService.fetchCurrentUser();
      _status = AuthStatus.connecte;
      notifyListeners();
    } on ApiException catch (e) {
      // 403 : compte suspendu ou banni, le backend a révoqué le jeton.
      if (e.statusCode == 403) await _authService.logout();
      // 401 : jeton déjà effacé par ApiClient.
      // Serveur injoignable : jeton gardé, on réessaiera au prochain lancement.
      _setDeconnecte();
    }
  }

  /// Connexion par Keycloak. Lève une [ConnexionException] en cas d'échec.
  ///
  /// [abandonnee] est consulté à la fin : si l'utilisateur a quitté l'écran
  /// entre-temps, la session obtenue est refermée. [inscription] ouvre la
  /// création de compte.
  Future<void> connecter({
    required bool Function() abandonnee,
    bool inscription = false,
  }) async {
    final utilisateur = await _authService.connecterAvecKeycloak(
      inscription: inscription,
    );
    if (abandonnee()) {
      await _authService.logout();
      return;
    }
    _utilisateur = utilisateur;
    _errorMessage = null;
    _status = AuthStatus.connecte;
    notifyListeners();
  }

  /// Connexion de développement, sans Keycloak (backend en local).
  Future<void> loginDev() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _utilisateur = await _authService.devLogin();
      _status = AuthStatus.connecte;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _setDeconnecte();
  }

  void _setDeconnecte() {
    _utilisateur = null;
    _status = AuthStatus.deconnecte;
    notifyListeners();
  }
}
