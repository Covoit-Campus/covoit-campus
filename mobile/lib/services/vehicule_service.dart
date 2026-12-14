import '../models/vehicule.dart';
import 'api_client.dart';

/// Fiche d'un véhicule renvoyée par GET /v1/voitures/{plaque} (TS18).
class FicheVehiculeDonnees {
  const FicheVehiculeDonnees({
    required this.vehicule,
    required this.peutModifier,
  });

  final Vehicule vehicule;

  /// Vrai pour le propriétaire : l'appli affiche modifier et supprimer.
  final bool peutModifier;

  factory FicheVehiculeDonnees.fromJson(Map<String, dynamic> json) {
    return FicheVehiculeDonnees(
      vehicule: Vehicule.fromJson(json),
      peutModifier: json['peut_modifier'] as bool? ?? false,
    );
  }
}

/// Consultation d'un véhicule (US37).
class VehiculeService {
  VehiculeService(this._client);

  final ApiClient _client;

  /// GET /v1/voitures/{plaque}. Laravel emballe la ressource dans « data ».
  Future<FicheVehiculeDonnees> fetchVehicule(String plaque) async {
    final body = await _client.get(
      '/v1/voitures/${Uri.encodeComponent(plaque)}',
    ) as Map<String, dynamic>;
    return FicheVehiculeDonnees.fromJson(body['data'] as Map<String, dynamic>);
  }
}
