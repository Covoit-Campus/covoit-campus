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
    } on ApiException {
      // 401 : jeton déjà effacé par ApiClient.
      // Serveur injoignable : jeton gardé, on réessaiera au prochain lancement.
      _setDeconnecte();
    }
  }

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
