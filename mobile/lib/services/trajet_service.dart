import '../models/adresse.dart';
import '../models/heure.dart';
import '../models/itineraire_trajet.dart';
import '../models/mon_trajet.dart';
import '../models/passager.dart';
import '../models/trajet_detail.dart';
import '../models/trajet_trouve.dart';
import 'api_client.dart';

/// Une page de la liste « Mes trajets ».
class PageMesTrajets {
  const PageMesTrajets({required this.trajets, required this.derniere});

  final List<MonTrajet> trajets;

  /// Vrai s'il n'y a plus de page après celle-ci.
  final bool derniere;
}

/// Trajets du membre connecté (US09), détail d'un trajet (US15) et
/// recherche de trajets (US14).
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

  /// POST /v1/trajets/{id}/annulation (TS29) : le conducteur annule son trajet
  /// avec une raison. Lève une [ApiException] 409 si le trajet est déjà
  /// annulé, terminé ou parti.
  Future<TrajetDetail> annuler(int id, String motif) async {
    final body =
        await _client.post(
              '/v1/trajets/$id/annulation',
              body: {'motif': motif},
            )
            as Map<String, dynamic>;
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

  /// GET /v1/trajets (TS31), route publique : trajets publiés le jour
  /// [date] entre [depart] et [arrivee], 20 par page.
  ///
  /// Un campus est envoyé par son identifiant, une autre adresse par sa
  /// ville. L'heure est celle du cours du passager (règle 2.4) :
  /// [heureArrivee] vers un campus (trajets qui arrivent dans l'heure qui
  /// précède), sinon [heure] (trajets qui partent à partir de cette heure).
  /// Jamais les deux ensemble : l'API répondrait 422.
  Future<PageRecherche> rechercher({
    required Adresse depart,
    required Adresse arrivee,
    required DateTime date,
    Heure? heure,
    Heure? heureArrivee,
    int places = 1,
    int page = 1,
  }) async {
    assert(
      heure == null || heureArrivee == null,
      'heure et heureArrivee ne vont jamais ensemble',
    );
    final criteres = {
      ...criteresLieu(depart, 'depart'),
      ...criteresLieu(arrivee, 'arrivee'),
      'date':
          '${date.year}-${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}',
      if (heureArrivee != null)
        'heure_arrivee': texteHeure(heureArrivee)
      else if (heure != null)
        'heure': texteHeure(heure),
      'places': '$places',
      'page': '$page',
    };
    final body = await _client.get(
      '/v1/trajets?${Uri(queryParameters: criteres).query}',
    ) as Map<String, dynamic>;
    final meta = body['meta'] as Map<String, dynamic>;
    return PageRecherche(
      trajets: [
        for (final t in body['data'] as List<dynamic>)
          TrajetTrouve.fromJson(t as Map<String, dynamic>),
      ],
      derniere: (meta['current_page'] as int) >= (meta['last_page'] as int),
      total: meta['total'] as int,
    );
  }

  /// Un campus par son identifiant (sinon tous les trajets de sa ville
  /// sortiraient), une autre adresse par sa ville.
  static Map<String, String> criteresLieu(Adresse lieu, String sens) {
    final idCampus = lieu.idCampus;
    return idCampus != null
        ? {'id_campus_$sens': '$idCampus'}
        : {'ville_$sens': lieu.ville};
  }

  /// Adresse enregistrée : celle du campus plutôt que « Campus Nive ».
  static String _adresseComplete(Adresse adresse) =>
      adresse.adresseCampus ?? adresse.libelle;
}
