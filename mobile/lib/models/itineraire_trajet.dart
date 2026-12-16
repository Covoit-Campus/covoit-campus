import 'package:latlong2/latlong.dart';

import 'trajet_detail.dart';

/// Itinéraire d'un trajet (GET /v1/trajets/{id}/itineraire, TS35).
class ItineraireTrajet {
  const ItineraireTrajet({
    required this.idTrajet,
    required this.statut,
    required this.dateHeureDepart,
    required this.dateHeureArrivee,
    required this.distanceKm,
    required this.dureeMinutes,
    required this.depart,
    required this.arrivee,
    required this.pointsRendezVous,
    this.trace,
    this.messageTrace,
  });

  final int idTrajet;
  final String statut;

  /// Heures locales du téléphone.
  final DateTime dateHeureDepart;
  final DateTime dateHeureArrivee;

  final double distanceKm;
  final int dureeMinutes;
  final LieuTrajet depart;
  final LieuTrajet arrivee;

  /// Dans l'ordre de passage. Vide : itinéraire direct (A1).
  final List<PointRendezVous> pointsRendezVous;

  /// Tracé de la route. Null si OSRM n'a pas pu le donner (E1).
  final List<LatLng>? trace;

  /// Raison de l'absence de tracé, à afficher à la place de la carte.
  final String? messageTrace;

  bool get direct => pointsRendezVous.isEmpty;

  /// « 14 km » ou « 6,4 km ».
  String get texteDistance => distanceKm == distanceKm.roundToDouble()
      ? '${distanceKm.round()} km'
      : '${distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km';

  /// « 20 min » ou « 1 h 05 ».
  String get texteDuree => dureeMinutes < 60
      ? '$dureeMinutes min'
      : '${dureeMinutes ~/ 60} h ${(dureeMinutes % 60).toString().padLeft(2, '0')}';

  factory ItineraireTrajet.fromJson(Map<String, dynamic> json) {
    final trace = json['trace'] as List<dynamic>?;
    return ItineraireTrajet(
      idTrajet: json['id_trajet'] as int,
      statut: json['statut_trajet'] as String,
      dateHeureDepart: DateTime.parse(
        json['date_heure_depart'] as String,
      ).toLocal(),
      dateHeureArrivee: DateTime.parse(
        json['date_heure_arrivee'] as String,
      ).toLocal(),
      distanceKm: (json['distance_km'] as num).toDouble(),
      dureeMinutes: (json['duree_estimee_minutes'] as num).toInt(),
      depart: LieuTrajet.fromJson(json['depart'] as Map<String, dynamic>),
      arrivee: LieuTrajet.fromJson(json['arrivee'] as Map<String, dynamic>),
      pointsRendezVous: [
        for (final p in json['points_rendez_vous'] as List<dynamic>? ?? const [])
          PointRendezVous.fromJson(p as Map<String, dynamic>),
      ],
      // [latitude, longitude] pour chaque point du trace
      trace: trace == null
          ? null
          : [
              for (final p in trace)
                LatLng(
                  ((p as List<dynamic>)[0] as num).toDouble(),
                  (p[1] as num).toDouble(),
                ),
            ],
      messageTrace: json['message_trace'] as String?,
    );
  }
}
