/// Membre connecté.
class Utilisateur {
  const Utilisateur({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
  });

  final int id;
  final String nom;
  final String prenom;
  final String email;

  String get nomComplet => '$prenom $nom';

  /// Accepte les deux formats du backend :
  /// - /v1/dev/login : id, email
  /// - /v1/user : id_utilisateur, email_universitaire
  factory Utilisateur.fromJson(Map<String, dynamic> json) {
    return Utilisateur(
      id: (json['id'] ?? json['id_utilisateur']) as int,
      nom: json['nom'] as String,
      prenom: json['prenom'] as String,
      email: (json['email'] ?? json['email_universitaire']) as String,
    );
  }
}
