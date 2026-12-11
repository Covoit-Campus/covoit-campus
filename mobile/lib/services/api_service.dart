import 'api_client.dart';

/// Appels « techniques » de l'API (santé du serveur).
class ApiService {
  ApiService(this._client);

  final ApiClient _client;

  Future<String> ping() async {
    final data = await _client.get('/v1/health') as Map<String, dynamic>;
    return data['status'] as String;
  }
}
