import 'package:flutter/foundation.dart';

import '../models/utilisateur.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/push_service.dart';

enum AuthStatus { inconnu, connecte, deconnecte }

/// État d'authentification de l'application.
/// Utilisé par le router pour protéger les routes privées.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._authService, ApiClient apiClient, {PushService? push})
    : _push = push ?? PushService.inactif() {
    // Gestion globale des 401 : n'importe quel appel API refusé déconnecte.
    apiClient.onUnauthorized = _sessionExpiree;
  }

  static const messageAuRevoir =
      "Vous êtes déconnecté. À bientôt sur Covoit'Campus !";
  static const messageSessionExpiree =
      'Votre session a expiré, reconnectez-vous.';

  final AuthService _authService;

  /// Abonnement aux notifications push du membre connecté (TS40).
  final PushService _push;

  AuthStatus _status = AuthStatus.inconnu;
  Utilisateur? _utilisateur;
  bool _isLoading = false;
  String? _errorMessage;
  String? _messageDeconnexion;
  bool _deconnexionEnCours = false;

  AuthStatus get status => _status;
  Utilisateur? get utilisateur => _utilisateur;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Bandeau de l'accueil non identifié après une déconnexion (TS11),
  /// ou null s'il n'y a rien à annoncer.
  String? get messageDeconnexion => _messageDeconnexion;
  bool get estConnecte => _status == AuthStatus.connecte;

  /// Au démarrage : reprend la session si un jeton valide est enregistré.
  Future<void> init() async {
    if (!await _authService.hasToken()) {
      _setDeconnecte();
      return;
    }
    try {
      _setConnecte(await _authService.fetchCurrentUser());
    } on UnauthorizedException {
      // Jeton effacé par ApiClient, déconnexion faite par _sessionExpiree.
    } on ApiException catch (e) {
      // 403 : compte suspendu ou banni, le backend a révoqué le jeton.
      if (e.statusCode == 403) await _authService.effacerJeton();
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
    _errorMessage = null;
    _setConnecte(utilisateur);
  }

  /// Connexion de développement, sans Keycloak (backend en local).
  Future<void> loginDev() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _setConnecte(await _authService.devLogin());
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Déconnexion demandée par l'utilisateur.
  Future<void> logout() async {
    _deconnexionEnCours = true;
    try {
      await _authService.logout();
    } finally {
      _deconnexionEnCours = false;
      _setDeconnecte(message: messageAuRevoir);
    }
  }

  /// À appeler quand l'utilisateur quitte l'accueil non identifié.
  void effacerMessageDeconnexion() {
    if (_messageDeconnexion == null) return;
    _messageDeconnexion = null;
    notifyListeners();
  }

  /// Réponse 401 de l'API. Ignorée pendant une déconnexion volontaire
  /// (logout() s'en charge) ou si personne n'est connecté.
  void _sessionExpiree() {
    if (_deconnexionEnCours || _status == AuthStatus.deconnecte) return;
    _setDeconnecte(message: messageSessionExpiree);
  }

  void _setConnecte(Utilisateur utilisateur) {
    _utilisateur = utilisateur;
    _messageDeconnexion = null;
    _status = AuthStatus.connecte;
    notifyListeners();
    _push.abonner(utilisateur.topicPush);
  }

  void _setDeconnecte({String? message}) {
    _push.desabonner();
    _utilisateur = null;
    _messageDeconnexion = message;
    _status = AuthStatus.deconnecte;
    notifyListeners();
  }
}
