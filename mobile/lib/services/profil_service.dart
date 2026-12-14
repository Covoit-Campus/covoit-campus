import 'package:http/http.dart' as http;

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

  /// PATCH /v1/me (TS14). Une valeur null efface le champ côté serveur.
  ///
  /// Sans photo : PATCH en JSON.
  /// Avec photo : POST multipart avec _method=PATCH, car PHP ne lit pas
  /// les fichiers d'une vraie requête PATCH.
  Future<Profil> modifier({
    required String? genre,
    required String? telephone,
    required String? description,
    List<int>? photoOctets,
    String? photoNom,
  }) async {
    final champs = <String, String?>{
      'genre': genre,
      'telephone': telephone,
      'description': description,
    };

    final dynamic body;
    if (photoOctets == null) {
      body = await _client.patch('/v1/me', body: champs);
    } else {
      body = await _client.multipart(
        'POST',
        '/v1/me',
        // En multipart tout est texte : '' est converti en null par Laravel.
        champs: {
          '_method': 'PATCH',
          for (final c in champs.entries) c.key: c.value ?? '',
        },
        fichiers: [
          http.MultipartFile.fromBytes(
            'photo',
            photoOctets,
            filename: photoNom ?? 'photo.jpg',
          ),
        ],
      );
    }
    return Profil.fromJson(
      (body as Map<String, dynamic>)['data'] as Map<String, dynamic>,
    );
  }
}
