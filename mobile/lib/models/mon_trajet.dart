/// Un trajet de la liste « Mes trajets » (GET /v1/me/trajets, TS25).
class MonTrajet {
  const MonTrajet({
    required this.idTrajet,
    required this.dateHeureDepart,
    required this.villeDepart,
    required this.villeArrivee,
    required this.placesLibres,
    required this.statut,
  });

  static const statutPublie = 'publié';
  static const statutAnnule = 'annulé';
  static const statutTermine = 'terminé';

  final int idTrajet;

  /// Heure locale du téléphone.
  final DateTime dateHeureDepart;
  final String villeDepart;
  final String villeArrivee;
  final int placesLibres;

  /// « publié », « annulé » ou « terminé ».
  final String statut;

  /// Trajet publié sans place libre : badge « Complet » (maquette 33).
  bool get complet => statut == statutPublie && placesLibres == 0;

  factory MonTrajet.fromJson(Map<String, dynamic> json) => MonTrajet(
    idTrajet: json['id_trajet'] as int,
    dateHeureDepart: DateTime.parse(json['date_heure_depart'] as String)
        .toLocal(),
    villeDepart: json['ville_depart'] as String,
    villeArrivee: json['ville_arrivee'] as String,
    placesLibres: json['nb_places_passagers_libres'] as int,
    statut: json['statut_trajet'] as String,
  );
}
