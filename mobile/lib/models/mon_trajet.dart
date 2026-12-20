/// Un trajet de la liste « Mes trajets » (GET /v1/me/trajets, TS25).
class MonTrajet {
  const MonTrajet({
    required this.idTrajet,
    required this.dateHeureDepart,
    required this.villeDepart,
    required this.villeArrivee,
    required this.placesLibres,
    required this.statut,
    this.campusDepart,
    this.campusArrivee,
    this.nbPassagersConfirmes = 0,
    this.passagers = const [],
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

  /// Nom du campus quand le départ ou l'arrivée en est un.
  final String? campusDepart;
  final String? campusArrivee;

  final int nbPassagersConfirmes;

  /// Les 3 premiers passagers acceptés, pour les bulles de la carte.
  final List<PassagerBulle> passagers;

  /// « Campus Montaury » si le trajet part d'un campus, sinon la ville.
  String get depart =>
      campusDepart == null ? villeDepart : 'Campus $campusDepart';
  String get arrivee =>
      campusArrivee == null ? villeArrivee : 'Campus $campusArrivee';

  /// Trajet publié sans place libre : badge « Complet » (maquette 33).
  bool get complet => statut == statutPublie && placesLibres == 0;

  /// Trajet publié pas encore parti : onglet « À venir ».
  bool get aVenir =>
      statut == statutPublie && dateHeureDepart.isAfter(DateTime.now());

  factory MonTrajet.fromJson(Map<String, dynamic> json) => MonTrajet(
    idTrajet: json['id_trajet'] as int,
    dateHeureDepart: DateTime.parse(json['date_heure_depart'] as String)
        .toLocal(),
    villeDepart: json['ville_depart'] as String,
    villeArrivee: json['ville_arrivee'] as String,
    placesLibres: json['nb_places_passagers_libres'] as int,
    statut: json['statut_trajet'] as String,
    campusDepart: json['campus_depart'] as String?,
    campusArrivee: json['campus_arrivee'] as String?,
    nbPassagersConfirmes: json['nb_passagers_confirmes'] as int? ?? 0,
    passagers: [
      for (final p in json['passagers'] as List<dynamic>? ?? const [])
        PassagerBulle.fromJson(p as Map<String, dynamic>),
    ],
  );
}

/// Prénom et photo d'un passager accepté, affichés en bulle (maquette 33).
class PassagerBulle {
  const PassagerBulle({required this.prenom, this.photoUrl});

  final String prenom;
  final String? photoUrl;

  /// Première lettre du prénom, quand il n'y a pas de photo.
  String get initiale => prenom.isEmpty ? '?' : prenom[0].toUpperCase();

  factory PassagerBulle.fromJson(Map<String, dynamic> json) => PassagerBulle(
    prenom: json['prenom'] as String,
    photoUrl: json['photo_url'] as String?,
  );
}
