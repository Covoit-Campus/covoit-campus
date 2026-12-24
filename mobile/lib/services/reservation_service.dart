import '../models/ma_reservation.dart';
import 'api_client.dart';

/// Une page de la liste « Mes réservations ».
class PageMesReservations {
  const PageMesReservations({
    required this.reservations,
    required this.derniere,
  });

  final List<MaReservation> reservations;

  /// Vrai s'il n'y a plus de page après celle-ci.
  final bool derniere;
}

/// Réservations du membre connecté : liste (US17) et demande (US16).
/// L'annulation (US18) s'ajoutera ici.
class ReservationService {
  ReservationService(this._client);

  final ApiClient _client;

  /// GET /v1/me/reservations?page=n (TS51) : 20 par page, à venir d'abord.
  Future<PageMesReservations> fetchMesReservations({int page = 1}) async {
    final body = await _client.get(
      '/v1/me/reservations?page=$page',
    ) as Map<String, dynamic>;
    final meta = body['meta'] as Map<String, dynamic>;
    return PageMesReservations(
      reservations: [
        for (final r in body['data'] as List<dynamic>)
          MaReservation.fromJson(r as Map<String, dynamic>),
      ],
      derniere: (meta['current_page'] as int) >= (meta['last_page'] as int),
    );
  }

  /// POST /v1/trajets/{id}/reservations (TS41) : demande « en attente ». Sans
  /// [idPoint], le passager monte au départ. Lève une [ApiException] 409 si
  /// les places manquent, si une demande est déjà en cours ou si le trajet
  /// n'est plus disponible.
  Future<MaReservation> reserver(
    int idTrajet, {
    required int places,
    int? idPoint,
  }) async {
    final body = await _client.post(
      '/v1/trajets/$idTrajet/reservations',
      body: {'nb_places_reservees': places, 'id_point_rdv': idPoint},
    ) as Map<String, dynamic>;
    return MaReservation.fromJson(body['data'] as Map<String, dynamic>);
  }
}
