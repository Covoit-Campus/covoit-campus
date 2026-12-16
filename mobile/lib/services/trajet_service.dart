import '../models/itineraire_trajet.dart';
import '../models/mon_trajet.dart';
import '../models/passager.dart';
import '../models/trajet_detail.dart';
import 'api_client.dart';

/// Une page de la liste « Mes trajets ».
class PageMesTrajets {
  const PageMesTrajets({required this.trajets, required this.derniere});

  final List<MonTrajet> trajets;

  /// Vrai s'il n'y a plus de page après celle-ci.
  final bool derniere;
}

/// Trajets du membre connecté (US09) et détail d'un trajet (US15).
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

  /// GET /v1/trajets/{id} (TS33). Laravel emballe la ressource dans « data ».
  Future<TrajetDetail> fetchTrajet(int id) async {
    final body = await _client.get('/v1/trajets/$id') as Map<String, dynamic>;
    return TrajetDetail.fromJson(body['data'] as Map<String, dynamic>);
  }

  /// GET /v1/trajets/{id}/passagers (TS37) : passagers acceptés, conducteur
  /// seulement (403 sinon).
  Future<List<Passager>> fetchPassagers(int idTrajet) async {
    final body = await _client.get(
      '/v1/trajets/$idTrajet/passagers',
    ) as Map<String, dynamic>;
    return [
      for (final p in body['data'] as List<dynamic>)
        Passager.fromJson(p as Map<String, dynamic>),
    ];
  }

  /// GET /v1/trajets/{id}/itineraire (TS35) : étapes, distance, durée et
  /// tracé de la route pour la carte.
  Future<ItineraireTrajet> fetchItineraire(int id) async {
    final body =
        await _client.get('/v1/trajets/$id/itineraire') as Map<String, dynamic>;
    return ItineraireTrajet.fromJson(body['data'] as Map<String, dynamic>);
  }
}
