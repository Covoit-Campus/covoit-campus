import 'package:latlong2/latlong.dart';

import '../models/itineraire.dart';
import 'api_client.dart';

/// Aperçu d'un itinéraire (POST /v1/itineraires, TS22), utilisé avant de
/// publier ou de modifier un trajet. OSRM indisponible : ApiException 503
/// avec le message lisible du serveur.
class ItineraireService {
  ItineraireService(this._client);

  final ApiClient _client;

  Future<Itineraire> calculer({
    required LatLng depart,
    required LatLng arrivee,
    List<LatLng> pointsRendezVous = const [],
    DateTime? dateHeureDepart,
  }) async {
    final body = await _client.post(
      '/v1/itineraires',
      body: {
        'latitude_depart': depart.latitude,
        'longitude_depart': depart.longitude,
        'latitude_arrivee': arrivee.latitude,
        'longitude_arrivee': arrivee.longitude,
        'points_rendez_vous': [
          for (final point in pointsRendezVous)
            {
              'latitude_point': point.latitude,
              'longitude_point': point.longitude,
            },
        ],
        if (dateHeureDepart != null)
          'date_heure_depart': dateHeureDepart.toUtc().toIso8601String(),
      },
    ) as Map<String, dynamic>;
    return Itineraire.fromJson(body['data'] as Map<String, dynamic>);
  }
}
