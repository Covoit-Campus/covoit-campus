/// Une notification de l'écran Notifications (GET /v1/notifications, TS39).
///
/// Pas « Notification » : ce nom est déjà pris par Flutter.
class NotificationMembre {
  const NotificationMembre({
    required this.id,
    required this.titre,
    required this.contenu,
    required this.estLue,
    required this.dateEnvoi,
  });

  final int id;
  final String titre;
  final String contenu;

  /// État avant l'ouverture de l'écran : une notification non lue s'affiche
  /// en gras.
  final bool estLue;
  final DateTime dateEnvoi;

  factory NotificationMembre.fromJson(Map<String, dynamic> json) {
    return NotificationMembre(
      id: json['id_notification'] as int,
      titre: json['titre'] as String,
      contenu: json['contenu'] as String,
      estLue: json['est_lue'] as bool,
      dateEnvoi: DateTime.parse(json['date_envoie'] as String).toLocal(),
    );
  }
}
