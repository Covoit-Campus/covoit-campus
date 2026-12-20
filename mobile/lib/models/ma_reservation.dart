/// Une réservation de la liste « Mes réservations » (GET /v1/me/reservations,
/// TS51).
class MaReservation {
  const MaReservation({
    required this.idReservation,
    required this.statut,
    required this.nbPlaces,
    required this.aVenir,
    required this.lieuMontee,
    required this.trajet,
  });

  static const statutEnAttente = 'en attente';
  static const statutAcceptee = 'acceptée';
  static const statutRefusee = 'refusée';
  static const statutAnnulee = 'annulée';

  final int idReservation;

  /// « en attente », « acceptée », « refusée » ou « annulée ».
  final String statut;
  final int nbPlaces;

  /// Vrai si le trajet n'est pas encore parti (onglet « À venir »).
  final bool aVenir;
  final LieuMontee lieuMontee;
  final TrajetReserve trajet;

  /// A2 : seule une demande en attente ou acceptée d'un trajet à venir peut
  /// être annulée (US18).
  bool get annulable =>
      aVenir && (statut == statutEnAttente || statut == statutAcceptee);

  /// « 1 place réservée » ou « 2 places réservées » (maquette 61).
  String get placesReservees =>
      nbPlaces > 1 ? '$nbPlaces places réservées' : '1 place réservée';

  factory MaReservation.fromJson(Map<String, dynamic> json) => MaReservation(
    idReservation: json['id_reservation'] as int,
    statut: json['statut_reservation'] as String,
    nbPlaces: json['nb_places_reservees'] as int,
    aVenir: json['a_venir'] as bool,
    lieuMontee: LieuMontee.fromJson(
      json['lieu_montee'] as Map<String, dynamic>,
    ),
    trajet: TrajetReserve.fromJson(json['trajet'] as Map<String, dynamic>),
  );
}

/// Où le passager monte : un point de rendez-vous ou le départ du trajet.
class LieuMontee {
  const LieuMontee({required this.auDepart, required this.adresse, this.heure});

  final bool auDepart;
  final String adresse;

  /// Heure locale du téléphone ; null si l'heure de passage au point n'est
  /// pas connue.
  final DateTime? heure;

  factory LieuMontee.fromJson(Map<String, dynamic> json) => LieuMontee(
    auDepart: json['au_depart'] as bool,
    adresse: json['adresse'] as String,
    heure: switch (json['heure']) {
      final String h => DateTime.parse(h).toLocal(),
      _ => null,
    },
  );
}

/// Le trajet réservé, avec seulement ce que la liste et le détail affichent.
class TrajetReserve {
  const TrajetReserve({
    required this.idTrajet,
    required this.dateHeureDepart,
    required this.dateHeureArrivee,
    required this.villeDepart,
    required this.villeArrivee,
    required this.statut,
    required this.prenomConducteur,
    this.campusDepart,
    this.campusArrivee,
    this.photoConducteur,
  });

  final int idTrajet;

  /// Heures locales du téléphone.
  final DateTime dateHeureDepart;
  final DateTime dateHeureArrivee;
  final String villeDepart;
  final String villeArrivee;

  /// « publié », « annulé » ou « terminé ».
  final String statut;
  final String? campusDepart;
  final String? campusArrivee;
  final String prenomConducteur;
  final String? photoConducteur;

  /// « Campus Montaury » si le trajet part d'un campus, sinon la ville.
  String get depart =>
      campusDepart == null ? villeDepart : 'Campus $campusDepart';
  String get arrivee =>
      campusArrivee == null ? villeArrivee : 'Campus $campusArrivee';

  /// Première lettre du prénom, quand il n'y a pas de photo.
  String get initiale => prenomConducteur.isEmpty
      ? '?'
      : prenomConducteur[0].toUpperCase();

  factory TrajetReserve.fromJson(Map<String, dynamic> json) {
    final conducteur = json['conducteur'] as Map<String, dynamic>;
    return TrajetReserve(
      idTrajet: json['id_trajet'] as int,
      dateHeureDepart: DateTime.parse(
        json['date_heure_depart'] as String,
      ).toLocal(),
      dateHeureArrivee: DateTime.parse(
        json['date_heure_arrivee'] as String,
      ).toLocal(),
      villeDepart: json['ville_depart'] as String,
      villeArrivee: json['ville_arrivee'] as String,
      statut: json['statut_trajet'] as String,
      campusDepart: json['campus_depart'] as String?,
      campusArrivee: json['campus_arrivee'] as String?,
      prenomConducteur: conducteur['prenom'] as String,
      photoConducteur: conducteur['photo_url'] as String?,
    );
  }
}
