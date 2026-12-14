import 'vehicule.dart';

/// Profil du membre connecté (GET /api/v1/me, ProfilResource côté backend).
class Profil {
  const Profil({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.emailUniversitaire,
    required this.typeMembre,
    this.genre,
    this.universite,
    this.campus,
    this.photoUrl,
    this.telephone,
    this.description,
    this.vehicules = const [],
  });

  final int id;
  final String nom;
  final String prenom;
  final String emailUniversitaire;
  final String typeMembre;

  /// Femme, Homme, Autre, ou null si non renseigné.
  final String? genre;
  final String? universite;
  final String? campus;
  final String? photoUrl;
  final String? telephone;
  final String? description;
  final List<Vehicule> vehicules;

  String get nomComplet => '$prenom $nom';

  /// Ex. « UT » pour Utilisateur TEST (affiché si pas de photo).
  String get initiales {
    final p = prenom.isNotEmpty ? prenom[0] : '';
    final n = nom.isNotEmpty ? nom[0] : '';
    return '$p$n'.toUpperCase();
  }

  /// Université, suivie du campus s'il est renseigné.
  String? get etablissement {
    if (universite == null) return campus;
    return campus == null ? universite : '$universite — $campus';
  }

  /// Liste vide = pas encore conducteur (bouton « Devenir conducteur »).
  bool get estConducteur => vehicules.isNotEmpty;

  factory Profil.fromJson(Map<String, dynamic> json) {
    final universite = json['universite'] as Map<String, dynamic>?;
    final campus = json['campus'] as Map<String, dynamic>?;
    final voitures = json['voitures'] as List<dynamic>? ?? const [];

    return Profil(
      id: json['id_utilisateur'] as int,
      nom: json['nom'] as String,
      prenom: json['prenom'] as String,
      emailUniversitaire: json['email_universitaire'] as String,
      typeMembre: json['type_membre'] as String,
      genre: json['genre'] as String?,
      universite: universite?['nom_univ'] as String?,
      campus: campus?['nom_campus'] as String?,
      photoUrl: json['photo_url'] as String?,
      telephone: json['telephone'] as String?,
      description: json['description'] as String?,
      vehicules: voitures
          .map((v) => Vehicule.fromJson(v as Map<String, dynamic>))
          .toList(),
    );
  }
}
