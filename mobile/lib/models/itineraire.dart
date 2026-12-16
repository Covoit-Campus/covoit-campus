import 'package:latlong2/latlong.dart';

/// Point de rendez-vous avec son heure de passage calculée par OSRM.
class PointPassage {
  const PointPassage({
    required this.ordre,
    required this.position,
    required this.minutesDepuisDepart,
    this.heurePassage,
  });

  final int ordre;
  final LatLng position;
  final int minutesDepuisDepart;

  /// Null si aucune date de départ n'a été envoyée.
  final DateTime? heurePassage;

  factory PointPassage.fromJson(Map<String, dynamic> json) {
    final heure = json['heure_passage'] as String?;
    return PointPassage(
      ordre: json['ordre_passage'] as int,
      position: LatLng(
        (json['latitude_point'] as num).toDouble(),
        (json['longitude_point'] as num).toDouble(),
      ),
      minutesDepuisDepart: json['minutes_depuis_depart'] as int,
      heurePassage: heure == null ? null : DateTime.parse(heure),
    );
  }
}

/// Résultat de POST /api/v1/itineraires (TS22) : rien n'est enregistré.
class Itineraire {
  const Itineraire({
    required this.distanceKm,
    required this.dureeMinutes,
    this.dateHeureDepart,
    this.dateHeureArrivee,
    this.pointsRendezVous = const [],
    this.trace = const [],
  });

  final double distanceKm;
  final int dureeMinutes;
  final DateTime? dateHeureDepart;
  final DateTime? dateHeureArrivee;
  final List<PointPassage> pointsRendezVous;

  /// Tracé de la route, pour CarteTrajet.
  final List<LatLng> trace;

  /// Ex. « 23,5 km ».
  String get distanceAffichee =>
      '${distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km';

  /// Ex. « 26 min » ou « 1 h 05 ».
  String get dureeAffichee {
    if (dureeMinutes < 60) return '$dureeMinutes min';
    final minutes = (dureeMinutes % 60).toString().padLeft(2, '0');
    return '${dureeMinutes ~/ 60} h $minutes';
  }

  factory Itineraire.fromJson(Map<String, dynamic> json) {
    DateTime? date(String cle) {
      final valeur = json[cle] as String?;
      return valeur == null ? null : DateTime.parse(valeur);
    }

    final points = json['points_rendez_vous'] as List<dynamic>? ?? const [];
    final trace = json['trace'] as List<dynamic>? ?? const [];

    return Itineraire(
      distanceKm: (json['distance_km'] as num).toDouble(),
      dureeMinutes: json['duree_estimee_minutes'] as int,
      dateHeureDepart: date('date_heure_depart'),
      dateHeureArrivee: date('date_heure_arrivee'),
      pointsRendezVous: points
          .map((p) => PointPassage.fromJson(p as Map<String, dynamic>))
          .toList(),
      // Le backend envoie [latitude, longitude].
      trace: trace.map((c) {
        final coordonnee = c as List<dynamic>;
        return LatLng(
          (coordonnee[0] as num).toDouble(),
          (coordonnee[1] as num).toDouble(),
        );
      }).toList(),
    );
  }
}
