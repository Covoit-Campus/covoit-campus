import '../models/mon_trajet.dart';
import 'api_client.dart';

/// Une page de la liste « Mes trajets ».
class PageMesTrajets {
  const PageMesTrajets({required this.trajets, required this.derniere});

  final List<MonTrajet> trajets;

  /// Vrai s'il n'y a plus de page après celle-ci.
  final bool derniere;
}

/// Trajets du membre connecté (US09).
class TrajetService {
  TrajetService(this._client);

  final ApiClient _client;

  /// GET /v1/me/trajets?page=n (TS25) : 20 trajets par page, à venir d'abord.
  Future<PageMesTrajets> fetchMesTrajets({int page = 1}) async {
    final body =
        await _client.get('/v1/me/trajets?page=$page') as Map<String, dynamic>;
    final meta = body['meta'] as Map<String, dynamic>;
    return PageMesTrajets(
      trajets: [
        for (final t in body['data'] as List<dynamic>)
          MonTrajet.fromJson(t as Map<String, dynamic>),
      ],
      derniere: (meta['current_page'] as int) >= (meta['last_page'] as int),
    );
  }
}
