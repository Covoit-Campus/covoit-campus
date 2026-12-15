import 'package:http/http.dart' as http;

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

  /// L'API ne renvoie la plaque qu'au propriétaire : pour un autre membre,
  /// on garde la [plaque] demandée, qui n'est pas affichée.
  factory FicheVehiculeDonnees.fromJson(
    Map<String, dynamic> json, {
    required String plaque,
  }) {
    return FicheVehiculeDonnees(
      vehicule: Vehicule.fromJson({'plaque_immatriculation': plaque, ...json}),
      peutModifier: json['peut_modifier'] as bool? ?? false,
    );
  }
}

/// Ajout (US36) et consultation (US37) d'un véhicule.
class VehiculeService {
  VehiculeService(this._client);

  final ApiClient _client;

  /// GET /v1/voitures/{plaque}. Laravel emballe la ressource dans « data ».
  Future<FicheVehiculeDonnees> fetchVehicule(String plaque) async {
    final body = await _client.get(
      '/v1/voitures/${Uri.encodeComponent(plaque)}',
    ) as Map<String, dynamic>;
    return FicheVehiculeDonnees.fromJson(
      body['data'] as Map<String, dynamic>,
      plaque: plaque,
    );
  }

  /// POST /v1/voitures (TS16) : ajoute un véhicule au membre connecté.
  /// Les champs facultatifs null ne sont pas envoyés.
  ///
  /// Lève une [ValidationException] (422) si un champ est refusé, ou une
  /// [ApiException] 409 si la plaque est déjà enregistrée.
  Future<Vehicule> ajouter({
    required String plaque,
    required String marque,
    required String modele,
    required String couleur,
    required int nbPlaces,
    int? annee,
    int? vignetteCritair,
    List<int>? photoOctets,
    String? photoNom,
  }) async {
    final champs = <String, Object>{
      'plaque_immatriculation': plaque,
      'marque': marque,
      'modele': modele,
      'couleur': couleur,
      'nb_places': nbPlaces,
      'annee': ?annee,
      'vignette_critair': ?vignetteCritair,
    };

    final dynamic body;
    if (photoOctets == null) {
      body = await _client.post('/v1/voitures', body: champs);
    } else {
      body = await _client.multipart(
        'POST',
        '/v1/voitures',
        champs: {for (final c in champs.entries) c.key: '${c.value}'},
        fichiers: [
          http.MultipartFile.fromBytes(
            'photo',
            photoOctets,
            filename: photoNom ?? 'photo.jpg',
          ),
        ],
      );
    }
    return Vehicule.fromJson(
      (body as Map<String, dynamic>)['data'] as Map<String, dynamic>,
    );
  }
}
