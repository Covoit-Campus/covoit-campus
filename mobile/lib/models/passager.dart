/// Point où monte un passager (null dans Passager s'il monte au départ).
class PointMontee {
  const PointMontee({
    required this.ordre,
    required this.adresse,
    this.heurePassage,
  });

  final int ordre;
  final String adresse;

  /// Heure locale du téléphone, null si elle n'a pas pu être calculée.
  final DateTime? heurePassage;

  factory PointMontee.fromJson(Map<String, dynamic> json) {
    final heure = json['heure_passage'] as String?;
    return PointMontee(
      ordre: json['ordre_passage'] as int,
      adresse: json['adresse_point'] as String,
      heurePassage: heure == null ? null : DateTime.parse(heure).toLocal(),
    );
  }
}

/// Passager accepté d'un trajet (GET /v1/trajets/{id}/passagers, TS37).
class Passager {
  const Passager({
    required this.idReservation,
    required this.idPassager,
    required this.prenom,
    required this.nom,
    required this.nbPlaces,
    this.photoUrl,
    this.point,
    this.note,
  });

  final int idReservation;
  final int idPassager;
  final String prenom;
  final String nom;
  final int nbPlaces;
  final String? photoUrl;
  final PointMontee? point;

  /// Toujours null jusqu'à la notation (V2).
  final double? note;

  String get nomComplet => '$prenom $nom';

  /// Ex. « LD » pour Léa Durand (affiché si pas de photo).
  String get initiales {
    final p = prenom.isNotEmpty ? prenom[0] : '';
    final n = nom.isNotEmpty ? nom[0] : '';
    return '$p$n'.toUpperCase();
  }

  /// « 1 place » ou « 2 places ».
  String get placesAffichees => nbPlaces > 1 ? '$nbPlaces places' : '1 place';

  factory Passager.fromJson(Map<String, dynamic> json) {
    final point = json['point_rendez_vous'] as Map<String, dynamic>?;
    return Passager(
      idReservation: json['id_reservation'] as int,
      idPassager: json['id_passager'] as int,
      prenom: json['prenom'] as String,
      nom: json['nom'] as String,
      nbPlaces: json['nb_places_reservees'] as int,
      photoUrl: json['photo_url'] as String?,
      point: point == null ? null : PointMontee.fromJson(point),
      note: (json['note'] as num?)?.toDouble(),
    );
  }
}
