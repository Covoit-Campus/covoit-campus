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

  /// Appelé après chaque 401 (branché plus tard sur la déconnexion).
  void Function()? onUnauthorized;

  static const _timeout = Duration(seconds: 15);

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

  Future<dynamic> _send(String method, String path, {Object? body}) async {
    final token = await _tokenStorage.read();

    final request = http.Request(method, Uri.parse('$_baseUrl$path'));
    request.headers['Accept'] = 'application/json';
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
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
}
