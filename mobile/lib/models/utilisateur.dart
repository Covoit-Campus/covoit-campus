/// Membre connecté.
class Utilisateur {
  const Utilisateur({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    this.role = roleMembre,
    this.topicPush,
  });

  /// Rôle par défaut (valeur de role_utilisateur côté backend).
  static const roleMembre = 'membre';
  static const roleAdminEtablissement = 'admin_etablissement';
  static const roleAdminApp = 'admin_app';

  final int id;
  final String nom;
  final String prenom;
  final String email;

  /// Rôle donné par le backend, utilisé pour choisir l'accueil.
  final String role;

  /// Topic FCM du membre (TS40), null si le backend ne le donne pas.
  final String? topicPush;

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
      role: json['role_utilisateur'] as String? ?? roleMembre,
      topicPush: json['topic_push'] as String?,
    );
  }
}
