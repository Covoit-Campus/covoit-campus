import 'package:latlong2/latlong.dart';

/// Lieu choisi dans un ChampAdresse : adresse de l'IGN ou campus (TS21).
///
/// Contient tout ce que demande la publication d'un trajet : [libelle] pour
/// `adresse_depart`, [ville], [latitude], [longitude] et [idCampus].
class Adresse {
  const Adresse({
    required this.libelle,
    required this.ville,
    required this.latitude,
    required this.longitude,
    this.codePostal,
    this.idCampus,
    this.adresseCampus,
  });

  /// Texte complet, ex. « Place des Basques 64100 Bayonne ».
  final String libelle;
  final String ville;
  final String? codePostal;
  final double latitude;
  final double longitude;

  /// Renseigné seulement pour un campus.
  final int? idCampus;
  final String? adresseCampus;

  bool get estCampus => idCampus != null;

  /// Pour CarteTrajet et ItineraireService (TS22).
  LatLng get position => LatLng(latitude, longitude);

  String get _finDuLibelle => '$codePostal $ville';

  /// Première ligne d'une suggestion : le libellé sans la ville.
  String get titre => libelle.endsWith(' $_finDuLibelle')
      ? libelle.substring(0, libelle.length - _finDuLibelle.length - 1)
      : libelle;

  /// Deuxième ligne d'une suggestion.
  String get precision =>
      adresseCampus ?? (codePostal == null ? ville : _finDuLibelle);

  /// Une ligne de GET /v1/adresses.
  factory Adresse.fromJson(Map<String, dynamic> json) => Adresse(
    libelle: json['libelle'] as String,
    ville: json['ville'] as String,
    codePostal: json['code_postal'] as String?,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
  );

  /// Une ligne de GET /v1/campus. La ville n'y est pas séparée : on la lit à
  /// la fin de l'adresse (« 2 allée du Parc Montaury, 64600 Anglet »).
  factory Adresse.depuisCampus(Map<String, dynamic> json) {
    final adresse = json['adresse_campus'] as String;
    final fin = RegExp(r'(\d{5})\s+(.+)$').firstMatch(adresse);
    return Adresse(
      libelle: 'Campus ${json['nom_campus']}',
      ville: fin?.group(2) ?? '',
      codePostal: fin?.group(1),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      idCampus: json['id_campus'] as int,
      adresseCampus: adresse,
    );
  }
}
