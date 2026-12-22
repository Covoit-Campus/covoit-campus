import '../models/notification_membre.dart';
import 'api_client.dart';

/// Une page de l'écran Notifications.
class PageNotifications {
  const PageNotifications({
    required this.notifications,
    required this.derniere,
  });

  final List<NotificationMembre> notifications;

  /// Vrai s'il n'y a plus de page après celle-ci.
  final bool derniere;
}

/// Notifications du membre connecté (TS39 côté API, TS40 côté appli).
class NotificationService {
  NotificationService(this._client);

  final ApiClient _client;

  /// GET /v1/notifications?page=n : 20 par page, la plus récente d'abord.
  /// Les notifications renvoyées passent lues côté serveur.
  Future<PageNotifications> fetchNotifications({int page = 1}) async {
    final body = await _client.get(
      '/v1/notifications?page=$page',
    ) as Map<String, dynamic>;
    final meta = body['meta'] as Map<String, dynamic>;
    return PageNotifications(
      notifications: [
        for (final n in body['data'] as List<dynamic>)
          NotificationMembre.fromJson(n as Map<String, dynamic>),
      ],
      derniere: (meta['current_page'] as int) >= (meta['last_page'] as int),
    );
  }
}
