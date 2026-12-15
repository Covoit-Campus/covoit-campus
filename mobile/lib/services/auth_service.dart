import 'dart:async';

import 'package:flutter/services.dart';

import '../models/utilisateur.dart';
import 'api_client.dart';
import 'api_service.dart';
import 'navigateur_auth.dart';
import 'token_storage.dart';

/// Raisons pour lesquelles une connexion par Keycloak n'aboutit pas.
enum EchecConnexion {
  /// L'utilisateur a fermé le navigateur ou annulé.
  annulee,

  /// Code ou session de connexion expirés : il suffit de recommencer.
  expiree,

  /// Trop d'essais en une minute (429).
  tropDeTentatives,

  /// Compte banni, suspendu ou non autorisé.
  accesRefuse,

  /// API ou Keycloak injoignable.
  indisponible,
}

/// Échec d'une connexion par Keycloak, avec le texte à afficher.
class ConnexionException implements Exception {
  const ConnexionException(this.echec, this.message);

  final EchecConnexion echec;
  final String message;

  @override
  String toString() => message;
}

/// Appels d'authentification et gestion du jeton.
class AuthService {
  AuthService(
    this._client,
    this._tokenStorage, {
    this._navigateur = const NavigateurAuth(),
  });

  final ApiClient _client;
  final TokenStorage _tokenStorage;
  final NavigateurAuth _navigateur;

  /// L'utilisateur ne doit pas attendre si le serveur ne répond pas.
  static const _attenteDeconnexion = Duration(seconds: 5);

  static const _pageConnexion = '/auth/keycloak';

  /// Même page, ouverte directement sur le formulaire d'inscription.
  static const _pageInscription = '$_pageConnexion?inscription=1';

  static const _indisponible = ConnexionException(
    EchecConnexion.indisponible,
    "Le serveur d'authentification (Keycloak) ne répond pas pour le moment. "
    "Aucune donnée n'a été perdue : réessayez dans quelques minutes.",
  );
  static const _annulee = ConnexionException(
    EchecConnexion.annulee,
    'Connexion annulée.',
  );
  static const _expiree = ConnexionException(
    EchecConnexion.expiree,
    'La connexion a expiré, recommencez.',
  );
  static const _tropDeTentatives = ConnexionException(
    EchecConnexion.tropDeTentatives,
    'Trop de tentatives de connexion. Patientez une minute avant de '
    'réessayer.',
  );

  Future<bool> hasToken() async => await _tokenStorage.read() != null;

  /// Connexion complète : page Keycloak dans le navigateur intégré, échange
  /// du code reçu contre un jeton, puis lecture du profil.
  ///
  /// Avec [inscription], Keycloak s'ouvre sur la création de compte.
  /// Lève une [ConnexionException] si la connexion n'aboutit pas.
  Future<Utilisateur> connecterAvecKeycloak({bool inscription = false}) async {
    try {
      // Inutile d'ouvrir le navigateur si l'API ne répond pas.
      await ApiService(_client).ping();

      final retour = await _navigateur.ouvrir(
        _client.urlWeb(inscription ? _pageInscription : _pageConnexion),
      );
      if (retour == null) throw await _raisonFermeture();

      await _echangerCode(_lireCode(retour));
      return await _chargerProfil();
    } on ApiException catch (e) {
      throw _depuisApi(e);
    } on PlatformException {
      // Aucun navigateur utilisable sur le téléphone.
      throw const ConnexionException(
        EchecConnexion.indisponible,
        "Impossible d'ouvrir la page de connexion. Vérifiez qu'un navigateur "
        'est installé sur votre téléphone.',
      );
    }
  }

  /// Navigateur fermé sans réponse : annulation, ou page qui ne s'affichait
  /// pas (Keycloak éteint, trop d'essais) ?
  Future<ConnexionException> _raisonFermeture() async {
    final page = await _client.getPage(_client.urlWeb(_pageConnexion));
    if (page.statusCode == 429) return _tropDeTentatives;

    final keycloak = Uri.tryParse(page.headers['location'] ?? '');
    if (keycloak == null || !keycloak.hasAuthority) return _indisponible;

    final reponse = await _client.getPage(keycloak);
    return reponse.statusCode >= 500 ? _indisponible : _annulee;
  }

  /// Code à usage unique contenu dans covoitcampus://auth?code=...
  String _lireCode(Uri retour) {
    final erreur = retour.queryParameters['erreur'];
    if (erreur != null) throw _depuisDeepLink(erreur);

    final code = retour.queryParameters['code'];
    if (code == null || code.isEmpty) throw _expiree;
    return code;
  }

  Future<void> _echangerCode(String code) async {
    final data = await _client.post(
      '/v1/auth/token',
      body: {'code': code, 'appareil': await _tokenStorage.nomAppareil()},
    ) as Map<String, dynamic>;
    await _tokenStorage.save(data['token'] as String);
  }

  /// Le profil contient aussi le rôle. S'il est illisible, on ne garde pas
  /// une session à moitié ouverte.
  Future<Utilisateur> _chargerProfil() async {
    try {
      return await fetchCurrentUser();
    } on ApiException {
      await _tokenStorage.clear();
      rethrow;
    }
  }

  /// Raisons envoyées par le backend dans covoitcampus://auth?erreur=...
  /// (voir ConnexionRefuseeException côté API).
  ConnexionException _depuisDeepLink(String raison) => switch (raison) {
    'connexion_annulee' => _annulee,
    'session_expiree' => _expiree,
    'keycloak_indisponible' => _indisponible,
    'compte_banni' => const ConnexionException(
      EchecConnexion.accesRefuse,
      "Votre identification auprès de l'Université de Pau et des Pays de "
      "l'Adour a réussi, mais votre compte Covoit'Campus a été banni par "
      "l'administrateur de l'application à la suite de signalements répétés. "
      "Vous ne pouvez plus accéder à l'application.",
    ),
    'compte_suspendu' => const ConnexionException(
      EchecConnexion.accesRefuse,
      "Votre compte est suspendu. Contactez l'administrateur de votre "
      'établissement.',
    ),
    'email_non_verifie' => const ConnexionException(
      EchecConnexion.accesRefuse,
      'Vérifiez votre adresse e-mail avec le lien reçu avant de vous '
      'connecter.',
    ),
    'universite_inconnue' => const ConnexionException(
      EchecConnexion.accesRefuse,
      "Votre établissement n'est pas partenaire de Covoit'Campus.",
    ),
    _ => _indisponible,
  };

  ConnexionException _depuisApi(ApiException e) => switch (e.statusCode) {
    401 || 422 => _expiree,
    403 => ConnexionException(EchecConnexion.accesRefuse, e.message),
    429 => _tropDeTentatives,
    _ => _indisponible,
  };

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

  /// Déconnexion (TS11) : l'API révoque le jeton et ferme la session
  /// Keycloak, puis le jeton est effacé du téléphone.
  ///
  /// Sans réseau ou avec un jeton déjà expiré, on se déconnecte quand même.
  Future<void> logout() async {
    try {
      await _client.post('/v1/auth/logout').timeout(_attenteDeconnexion);
    } on ApiException {
      // Rien à faire de plus : le jeton est effacé ci-dessous.
    } on TimeoutException {
      // Idem.
    } finally {
      await effacerJeton();
    }
  }

  /// Efface le jeton du téléphone, sans appeler l'API.
  Future<void> effacerJeton() => _tokenStorage.clear();
}
