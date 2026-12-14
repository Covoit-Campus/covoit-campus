/// Voiture d'un conducteur (VoitureResource côté backend).
class Vehicule {
  const Vehicule({
    required this.plaqueImmatriculation,
    required this.marque,
    required this.modele,
    this.annee,
    this.couleur,
    this.nbPlaces,
    this.vignetteCritair,
    this.photoUrl,
  });

  final String plaqueImmatriculation;
  final String marque;
  final String modele;
  final int? annee;
  final String? couleur;
  final int? nbPlaces;
  final String? vignetteCritair;
  final String? photoUrl;

  String get nomComplet => '$marque $modele';

  factory Vehicule.fromJson(Map<String, dynamic> json) {
    return Vehicule(
      plaqueImmatriculation: json['plaque_immatriculation'] as String,
      marque: json['marque'] as String,
      modele: json['modele'] as String,
      annee: (json['annee'] as num?)?.toInt(),
      couleur: json['couleur'] as String?,
      nbPlaces: (json['nb_places'] as num?)?.toInt(),
      vignetteCritair: json['vignette_critair']?.toString(),
      photoUrl: json['photo_url_voiture'] as String?,
    );
  }
}
