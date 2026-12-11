import '../models/utilisateur.dart';
import 'api_client.dart';
import 'token_storage.dart';

/// Appels d'authentification et gestion du jeton.
class AuthService {
  AuthService(this._client, this._tokenStorage);

  final ApiClient _client;
  final TokenStorage _tokenStorage;

  Future<bool> hasToken() async => await _tokenStorage.read() != null;

  /// Connexion de développement : backend en local uniquement, sans Keycloak.
  Future<Utilisateur> devLogin() async {
    final data = await _client.post('/v1/dev/login') as Map<String, dynamic>;
    await _tokenStorage.save(data['token'] as String);
    return Utilisateur.fromJson(data['utilisateur'] as Map<String, dynamic>);
  }

  /// Utilisateur correspondant au jeton enregistré.
  Future<Utilisateur> fetchCurrentUser() async {
    final data = await _client.get('/v1/user') as Map<String, dynamic>;
    return Utilisateur.fromJson(data);
  }

  /// Pas de route de déconnexion côté backend : on efface le jeton.
  Future<void> logout() => _tokenStorage.clear();
}
