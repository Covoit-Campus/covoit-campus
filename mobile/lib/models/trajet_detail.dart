import 'package:latlong2/latlong.dart';

/// Détail d'un trajet (GET /v1/trajets/{id}, TS33).
class TrajetDetail {
  const TrajetDetail({
    required this.idTrajet,
    required this.statut,
    required this.dateHeureDepart,
    required this.dateHeureArrivee,
    required this.depart,
    required this.arrivee,
    required this.distanceKm,
    required this.dureeMinutes,
    required this.placesProposees,
    required this.placesLibres,
    required this.pointsRendezVous,
    required this.conducteur,
    required this.voiture,
    required this.estConducteur,
  });

  static const statutPublie = 'publié';
  static const statutAnnule = 'annulé';
  static const statutTermine = 'terminé';

  final int idTrajet;

  /// « publié », « annulé » ou « terminé ».
  final String statut;

  /// Heures locales du téléphone.
  final DateTime dateHeureDepart;
  final DateTime dateHeureArrivee;

  final LieuTrajet depart;
  final LieuTrajet arrivee;
  final double distanceKm;
  final int dureeMinutes;
  final int placesProposees;
  final int placesLibres;

  /// Dans l'ordre de passage.
  final List<PointRendezVous> pointsRendezVous;

  final ConducteurTrajet conducteur;
  final VoitureTrajet voiture;

  /// Vrai si le membre connecté est le conducteur : l'écran affiche
  /// « Modifier », « Annuler le trajet » et « Voir les passagers ».
  final bool estConducteur;

  bool get publie => statut == statutPublie;
  bool get annule => statut == statutAnnule;
  bool get termine => statut == statutTermine;
  bool get complet => publie && placesLibres == 0;
  int get placesReservees => placesProposees - placesLibres;

  factory TrajetDetail.fromJson(Map<String, dynamic> json) => TrajetDetail(
    idTrajet: json['id_trajet'] as int,
    statut: json['statut_trajet'] as String,
    dateHeureDepart: DateTime.parse(
      json['date_heure_depart'] as String,
    ).toLocal(),
    dateHeureArrivee: DateTime.parse(
      json['date_heure_arrivee'] as String,
    ).toLocal(),
    depart: LieuTrajet.fromJson(json['depart'] as Map<String, dynamic>),
    arrivee: LieuTrajet.fromJson(json['arrivee'] as Map<String, dynamic>),
    distanceKm: (json['distance_km'] as num).toDouble(),
    dureeMinutes: (json['duree_estimee_minutes'] as num).toInt(),
    placesProposees: json['nb_places_passagers_proposees'] as int,
    placesLibres: json['nb_places_passagers_libres'] as int,
    pointsRendezVous: [
      for (final p in json['points_rendez_vous'] as List<dynamic>? ?? const [])
        PointRendezVous.fromJson(p as Map<String, dynamic>),
    ],
    conducteur: ConducteurTrajet.fromJson(
      json['conducteur'] as Map<String, dynamic>,
    ),
    voiture: VoitureTrajet.fromJson(json['voiture'] as Map<String, dynamic>),
    estConducteur: json['est_conducteur'] as bool? ?? false,
  );
}

/// Départ ou arrivée d'un trajet.
class LieuTrajet {
  const LieuTrajet({
    required this.adresse,
    required this.ville,
    required this.position,
    this.campus,
  });

  final String adresse;
  final String ville;
  final LatLng position;

  /// Nom du campus quand le lieu en est un (ex. « Montaury »).
  final String? campus;

  /// « Campus Montaury » pour un campus, sinon la ville.
  String get nom => campus == null ? ville : 'Campus $campus';

  factory LieuTrajet.fromJson(Map<String, dynamic> json) => LieuTrajet(
    adresse: json['adresse'] as String,
    ville: json['ville'] as String,
    position: LatLng(
      (json['latitude'] as num).toDouble(),
      (json['longitude'] as num).toDouble(),
    ),
    campus: json['campus'] as String?,
  );
}

/// Point de rendez-vous entre le départ et l'arrivée.
class PointRendezVous {
  const PointRendezVous({
    required this.ordre,
    required this.adresse,
    required this.position,
    this.heurePassage,
  });

  final int ordre;
  final String adresse;
  final LatLng position;

  /// Heure locale de passage calculée par l'API (null si inconnue).
  final DateTime? heurePassage;

  factory PointRendezVous.fromJson(Map<String, dynamic> json) =>
      PointRendezVous(
        ordre: json['ordre_passage'] as int,
        adresse: json['adresse'] as String,
        position: LatLng(
          (json['latitude'] as num).toDouble(),
          (json['longitude'] as num).toDouble(),
        ),
        heurePassage: json['heure_passage'] == null
            ? null
            : DateTime.parse(json['heure_passage'] as String).toLocal(),
      );
}

/// Conducteur du trajet : prénom, nom et photo seulement.
class ConducteurTrajet {
  const ConducteurTrajet({
    required this.prenom,
    required this.nom,
    this.photoUrl,
  });

  final String prenom;
  final String nom;
  final String? photoUrl;

  /// « Lucas M. », comme sur la maquette.
  String get nomCourt =>
      nom.isEmpty ? prenom : '$prenom ${nom[0].toUpperCase()}.';

  String get initiale => prenom.isEmpty ? '?' : prenom[0].toUpperCase();

  factory ConducteurTrajet.fromJson(Map<String, dynamic> json) =>
      ConducteurTrajet(
        prenom: json['prenom'] as String,
        nom: json['nom'] as String,
        photoUrl: json['photo_url'] as String?,
      );
}

/// Véhicule du trajet. La plaque n'est donnée qu'au conducteur et aux
/// passagers acceptés : sans elle, la fiche du véhicule ne s'ouvre pas.
class VoitureTrajet {
  const VoitureTrajet({
    required this.marque,
    required this.modele,
    this.plaque,
    this.couleur,
    this.vignetteCritair,
  });

  final String marque;
  final String modele;
  final String? plaque;
  final String? couleur;
  final String? vignetteCritair;

  /// « Peugeot 208 (Blanc) ».
  String get nom =>
      couleur == null ? '$marque $modele' : '$marque $modele ($couleur)';

  factory VoitureTrajet.fromJson(Map<String, dynamic> json) => VoitureTrajet(
    marque: json['marque'] as String,
    modele: json['modele'] as String,
    plaque: json['plaque_immatriculation'] as String?,
    couleur: json['couleur'] as String?,
    vignetteCritair: json['vignette_critair']?.toString(),
  );
}

/// Passager accepté d'un trajet (GET /v1/trajets/{id}/passagers, TS37).
/// Seul le conducteur du trajet reçoit cette liste.
class PassagerTrajet {
  const PassagerTrajet({
    required this.idReservation,
    required this.prenom,
    required this.nom,
    required this.nbPlaces,
    this.photoUrl,
    this.adresseRendezVous,
  });

  final int idReservation;
  final String prenom;
  final String nom;
  final int nbPlaces;
  final String? photoUrl;

  /// null : le passager monte au départ.
  final String? adresseRendezVous;

  /// « Sophie G. », comme sur la maquette.
  String get nomCourt =>
      nom.isEmpty ? prenom : '$prenom ${nom[0].toUpperCase()}.';

  String get initiale => prenom.isEmpty ? '?' : prenom[0].toUpperCase();

  factory PassagerTrajet.fromJson(Map<String, dynamic> json) {
    final point = json['point_rendez_vous'] as Map<String, dynamic>?;
    return PassagerTrajet(
      idReservation: json['id_reservation'] as int,
      prenom: json['prenom'] as String,
      nom: json['nom'] as String,
      nbPlaces: json['nb_places_reservees'] as int,
      photoUrl: json['photo_url'] as String?,
      adresseRendezVous: point?['adresse_point'] as String?,
    );
  }
}
