import '../models/profil.dart';
import 'api_client.dart';

/// Profil du membre connecté.
class ProfilService {
  ProfilService(this._client);

  final ApiClient _client;

  /// GET /v1/me. Laravel emballe la ressource dans « data ».
  Future<Profil> fetchMe() async {
    final body = await _client.get('/v1/me') as Map<String, dynamic>;
    return Profil.fromJson(body['data'] as Map<String, dynamic>);
  }
}
