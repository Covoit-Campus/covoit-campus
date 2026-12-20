/// Conducteur d'un trajet trouvé, donné seulement à un membre connecté.
class ConducteurTrouve {
  const ConducteurTrouve({
    required this.idUtilisateur,
    required this.prenom,
    this.photoUrl,
  });

  final int idUtilisateur;
  final String prenom;
  final String? photoUrl;

  /// Première lettre du prénom, quand il n'y a pas de photo.
  String get initiale => prenom.isEmpty ? '?' : prenom[0].toUpperCase();

  factory ConducteurTrouve.fromJson(Map<String, dynamic> json) =>
      ConducteurTrouve(
        idUtilisateur: json['id_utilisateur'] as int,
        prenom: json['prenom'] as String,
        photoUrl: json['photo_url'] as String?,
      );
}

/// Un trajet dans les résultats de recherche (GET /v1/trajets, TS31).
///
/// Sans connexion, l'API ne donne ni [idTrajet] ni [conducteur] : toucher le
/// trajet ouvre alors l'invitation à se connecter (A3).
class TrajetTrouve {
  const TrajetTrouve({
    required this.villeDepart,
    required this.villeArrivee,
    required this.dateHeureDepart,
    required this.dateHeureArrivee,
    required this.placesLibres,
    this.idTrajet,
    this.campusDepart,
    this.campusArrivee,
    this.conducteur,
  });

  final int? idTrajet;
  final String villeDepart;
  final String villeArrivee;

  /// Nom du campus quand le départ ou l'arrivée en est un.
  final String? campusDepart;
  final String? campusArrivee;

  /// Heures locales du téléphone.
  final DateTime dateHeureDepart;
  final DateTime dateHeureArrivee;
  final int placesLibres;
  final ConducteurTrouve? conducteur;

  /// « Campus Montaury » si le trajet part d'un campus, sinon la ville.
  String get depart =>
      campusDepart == null ? villeDepart : 'Campus $campusDepart';
  String get arrivee =>
      campusArrivee == null ? villeArrivee : 'Campus $campusArrivee';

  factory TrajetTrouve.fromJson(Map<String, dynamic> json) {
    final conducteur = json['conducteur'] as Map<String, dynamic>?;
    return TrajetTrouve(
      idTrajet: json['id_trajet'] as int?,
      villeDepart: json['ville_depart'] as String,
      campusDepart: json['campus_depart'] as String?,
      villeArrivee: json['ville_arrivee'] as String,
      campusArrivee: json['campus_arrivee'] as String?,
      dateHeureDepart: DateTime.parse(json['date_heure_depart'] as String)
          .toLocal(),
      dateHeureArrivee: DateTime.parse(json['date_heure_arrivee'] as String)
          .toLocal(),
      placesLibres: json['nb_places_passagers_libres'] as int,
      conducteur: conducteur == null
          ? null
          : ConducteurTrouve.fromJson(conducteur),
    );
  }
}

/// Une page de résultats (20 trajets par page).
class PageRecherche {
  const PageRecherche({
    required this.trajets,
    required this.derniere,
    required this.total,
  });

  final List<TrajetTrouve> trajets;

  /// Vrai s'il n'y a plus de page après celle-ci.
  final bool derniere;

  /// Nombre de trajets trouvés, toutes pages comprises.
  final int total;
}
