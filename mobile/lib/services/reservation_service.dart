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

/// Réservations du membre connecté (US17). La réservation (US16) et
/// l'annulation (US18) s'ajouteront ici.
class ReservationService {
  ReservationService(this._client);

  final ApiClient _client;

  /// GET /v1/me/reservations?page=n (TS51) : 20 par page, à venir d'abord.
  Future<PageMesReservations> fetchMesReservations({int page = 1}) async {
    final body =
        await _client.get('/v1/me/reservations?page=$page')
            as Map<String, dynamic>;
    final meta = body['meta'] as Map<String, dynamic>;
    return PageMesReservations(
      reservations: [
        for (final r in body['data'] as List<dynamic>)
          MaReservation.fromJson(r as Map<String, dynamic>),
      ],
      derniere: (meta['current_page'] as int) >= (meta['last_page'] as int),
    );
  }
}
