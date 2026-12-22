import 'package:flutter/foundation.dart';

import '../models/notification_membre.dart';
import '../services/api_client.dart';
import '../services/notification_service.dart';

enum NotificationsEtat { chargement, erreur, succes }

/// État de l'écran Notifications (TS40), ouvert par la cloche de l'accueil.
class NotificationsViewModel extends ChangeNotifier {
  NotificationsViewModel(this._service);

  final NotificationService _service;

  NotificationsEtat _etat = NotificationsEtat.chargement;
  final List<NotificationMembre> _notifications = [];
  String? _messageErreur;
  int _page = 0;
  bool _derniere = false;
  bool _chargeSuite = false;

  NotificationsEtat get etat => _etat;
  List<NotificationMembre> get notifications =>
      List.unmodifiable(_notifications);
  String? get messageErreur => _messageErreur;
  bool get aUneSuite => !_derniere;

  /// Charge (ou recharge) la première page.
  Future<void> charger() async {
    _etat = NotificationsEtat.chargement;
    _messageErreur = null;
    notifyListeners();

    try {
      final page = await _service.fetchNotifications();
      _notifications
        ..clear()
        ..addAll(page.notifications);
      _page = 1;
      _derniere = page.derniere;
      _etat = NotificationsEtat.succes;
    } on ApiException catch (e) {
      _messageErreur = e.message;
      _etat = NotificationsEtat.erreur;
    } catch (_) {
      _messageErreur = 'Réponse inattendue du serveur.';
      _etat = NotificationsEtat.erreur;
    }
    notifyListeners();
  }

  /// Page suivante, appelée en bas de la liste. Un échec laisse la liste
  /// affichée : le prochain défilement réessaie.
  Future<void> chargerSuite() async {
    if (_derniere || _chargeSuite || _etat != NotificationsEtat.succes) {
      return;
    }
    _chargeSuite = true;
    try {
      final page = await _service.fetchNotifications(page: _page + 1);
      _notifications.addAll(page.notifications);
      _page++;
      _derniere = page.derniere;
    } catch (_) {
      // la liste deja chargee reste a l'ecran
    }
    _chargeSuite = false;
    notifyListeners();
  }
}
