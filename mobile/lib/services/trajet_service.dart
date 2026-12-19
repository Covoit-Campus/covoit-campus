import '../models/adresse.dart';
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

  /// PATCH /v1/trajets/{id} (TS27) : seuls les [champs] envoyés changent.
  /// Renvoie le trajet mis à jour.
  ///
  /// Lève une [ValidationException] (422) si un champ est refusé, ou une
  /// [ApiException] 409 si le trajet est annulé ou parti, ou le créneau pris.
  Future<TrajetDetail> modifier(int id, Map<String, Object?> champs) async {
    final body = await _client.patch(
      '/v1/trajets/$id',
      body: champs,
    ) as Map<String, dynamic>;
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

  /// POST /v1/trajets (TS23) : publie un trajet et renvoie son identifiant.
  ///
  /// Lève une [ValidationException] (422) si une saisie est refusée, ou une
  /// [ApiException] 409 si le créneau est déjà pris ou si le maximum de
  /// 4 trajets par jour est atteint (A5), 503 si l'itinéraire est indisponible.
  Future<int> publier({
    required Adresse depart,
    required Adresse arrivee,
    required DateTime dateHeureDepart,
    required String plaque,
    required int nbPlaces,
    List<Adresse> pointsRendezVous = const [],
  }) async {
    final body = await _client.post(
      '/v1/trajets',
      body: {
        'adresse_depart': _adresseComplete(depart),
        'ville_depart': depart.ville,
        'latitude_depart': depart.latitude,
        'longitude_depart': depart.longitude,
        'id_campus_depart': ?depart.idCampus,
        'adresse_arrivee': _adresseComplete(arrivee),
        'ville_arrivee': arrivee.ville,
        'latitude_arrivee': arrivee.latitude,
        'longitude_arrivee': arrivee.longitude,
        'id_campus_arrivee': ?arrivee.idCampus,
        'date_heure_depart': dateHeureDepart.toUtc().toIso8601String(),
        'plaque_immatriculation': plaque,
        'nb_places_passagers_proposees': nbPlaces,
        'points_rendez_vous': [
          for (final point in pointsRendezVous)
            {
              'adresse_point': _adresseComplete(point),
              'latitude_point': point.latitude,
              'longitude_point': point.longitude,
            },
        ],
      },
    ) as Map<String, dynamic>;
    return (body['data'] as Map<String, dynamic>)['id_trajet'] as int;
  }

  /// Adresse enregistrée : celle du campus plutôt que « Campus Nive ».
  static String _adresseComplete(Adresse adresse) =>
      adresse.adresseCampus ?? adresse.libelle;
}
