import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'token_storage.dart';

/// Adresse de l'API selon l'environnement.
/// - Émulateur Android (défaut) : http://10.0.2.2:8000/api
/// - Simulateur iOS : flutter run --dart-define=API_BASE_URL=http://localhost:8000/api
/// - Vrai téléphone : `flutter run --dart-define=API_BASE_URL=http://IP_DU_PC:8000/api`
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000/api',
);

/// Erreur renvoyée par l'API (ou serveur injoignable si statusCode == null).
class ApiException implements Exception {
  ApiException(this.statusCode, this.message);

  final int? statusCode;
  final String message;

  @override
  String toString() => message;
}

/// Réponse 401 : jeton absent, invalide ou expiré.
class UnauthorizedException extends ApiException {
  UnauthorizedException()
    : super(401, 'Session expirée, veuillez vous reconnecter.');
}

/// Réponse 422 : saisie refusée par le serveur.
/// [erreurs] associe chaque champ (ex. « telephone ») à son premier message.
class ValidationException extends ApiException {
  ValidationException(String message, this.erreurs) : super(422, message);

  final Map<String, String> erreurs;
}

/// Client HTTP unique de l'application.
/// Ajoute le jeton Bearer et gère les 401 de façon globale.
class ApiClient {
  ApiClient({
    required this._tokenStorage,
    http.Client? httpClient,
    this._baseUrl = apiBaseUrl,
  }) : _http = httpClient ?? http.Client();

  final TokenStorage _tokenStorage;
  final http.Client _http;
  final String _baseUrl;

  /// Appelé après chaque 401 (branché sur la déconnexion).
  void Function()? onUnauthorized;

  static const _timeout = Duration(seconds: 30);

  Future<dynamic> get(String path) => _send('GET', path);

  Future<dynamic> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<dynamic> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  /// Adresse d'une page web du backend (hors /api), ex. /auth/keycloak.
  Uri urlWeb(String path) =>
      Uri.parse('${_baseUrl.replaceFirst(RegExp(r'/api/?$'), '')}$path');

  /// Appelle une page web sans jeton et sans suivre les redirections.
  /// Lève une [ApiException] si le serveur est injoignable.
  Future<http.Response> getPage(
    Uri url, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final request = http.Request('GET', url)..followRedirects = false;
    try {
      return await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on Exception {
      throw ApiException(null, 'Impossible de joindre le serveur.');
    }
  }

  /// Formulaire multipart (envoi de fichiers, ex. photo de profil).
  Future<dynamic> multipart(
    String method,
    String path, {
    Map<String, String> champs = const {},
    List<http.MultipartFile> fichiers = const [],
  }) {
    final request = http.MultipartRequest(method, Uri.parse('$_baseUrl$path'))
      ..fields.addAll(champs)
      ..files.addAll(fichiers);
    return _envoyer(request);
  }

  Future<dynamic> _send(String method, String path, {Object? body}) {
    final request = http.Request(method, Uri.parse('$_baseUrl$path'));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _envoyer(request);
  }

  /// Partie commune : en-têtes, envoi, 401, 422 et autres erreurs.
  Future<dynamic> _envoyer(http.BaseRequest request) async {
    final token = await _tokenStorage.read();
    request.headers['Accept'] = 'application/json';
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException(null, 'Le serveur ne répond pas.');
    } on Exception {
      throw ApiException(null, 'Impossible de joindre le serveur.');
    }

    final data = _decode(response);

    if (response.statusCode == 401) {
      await _tokenStorage.clear();
      onUnauthorized?.call();
      throw UnauthorizedException();
    }

    if (response.statusCode == 422) {
      throw ValidationException(
        _errorMessage(data, 422),
        _erreursParChamp(data),
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        response.statusCode,
        _errorMessage(data, response.statusCode),
      );
    }

    return data;
  }

  dynamic _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  String _errorMessage(dynamic data, int statusCode) {
    if (data is Map<String, dynamic> && data['message'] is String) {
      return data['message'] as String;
    }
    return 'Erreur serveur ($statusCode).';
  }

  /// Laravel : {"errors": {"telephone": ["message 1", "message 2"]}}.
  Map<String, String> _erreursParChamp(dynamic data) {
    final errors = data is Map<String, dynamic> ? data['errors'] : null;
    if (errors is! Map<String, dynamic>) return const {};
    return {
      for (final entree in errors.entries)
        if (entree.value is List && (entree.value as List).isNotEmpty)
          entree.key: (entree.value as List).first.toString(),
    };
  }
}
