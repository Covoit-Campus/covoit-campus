import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Notifications push (TS40, CGT V2 partie 3.6).
///
/// Le backend envoie chaque notification sur le topic du membre (son
/// identifiant Keycloak, donné par /v1/user dans topic_push). L'appli
/// s'abonne à ce topic après la connexion et s'en désabonne à la déconnexion :
/// aucun jeton d'appareil n'est envoyé au serveur.
///
/// Sans configuration Firebase (tests, CI, poste sans projet Firebase), cette
/// classe ne fait rien.
class PushService {
  PushService();

  /// Service qui ne fait rien (tests).
  factory PushService.inactif() = _PushInactif;

  /// Valeurs du projet Firebase, passées au lancement :
  /// `flutter run --dart-define-from-file=firebase.json` (fichier non versionné,
  /// voir firebase.example.json).
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  static bool get configure =>
      _apiKey != '' && _appId != '' && _senderId != '' && _projectId != '';

  /// Canal Android, le même que dans le backend (EnvoyerPush).
  static const _canal = AndroidNotificationChannel(
    'covoit_campus',
    "Covoit'Campus",
    description: 'Réservations, trajets et messages',
    importance: Importance.high,
  );

  final _locales = FlutterLocalNotificationsPlugin();
  bool _pret = false;
  String? _topic;
  int _numero = 0;

  /// Prépare Firebase et le canal Android, à appeler une fois au démarrage.
  Future<void> demarrer() async {
    if (!configure || _pret) return;
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: _apiKey,
          appId: _appId,
          messagingSenderId: _senderId,
          projectId: _projectId,
        ),
      );
      await _locales.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      await _locales
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_canal);
      // Appli ouverte : Android n'affiche rien tout seul, on le fait ici.
      FirebaseMessaging.onMessage.listen(_afficher);
      _pret = true;
    } catch (e) {
      // Sans push l'appli marche quand même (écran Notifications et e-mails).
      debugPrint('Push indisponible : $e');
    }
  }

  /// Après la connexion : demande la permission puis s'abonne au topic.
  Future<void> abonner(String? topic) async {
    if (!_pret || topic == null || topic == _topic) return;
    try {
      if (_topic != null) await desabonner();
      await FirebaseMessaging.instance.requestPermission();
      await FirebaseMessaging.instance.subscribeToTopic(topic);
      _topic = topic;
    } catch (e) {
      debugPrint('Abonnement push impossible : $e');
    }
  }

  /// À la déconnexion : plus aucune notification pour ce membre sur ce
  /// téléphone.
  Future<void> desabonner() async {
    final topic = _topic;
    if (!_pret || topic == null) return;
    _topic = null;
    try {
      await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
    } catch (e) {
      debugPrint('Désabonnement push impossible : $e');
    }
  }

  Future<void> _afficher(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _locales.show(
      id: _numero++,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _canal.id,
          _canal.name,
          channelDescription: _canal.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}

class _PushInactif extends PushService {
  @override
  Future<void> demarrer() async {}

  @override
  Future<void> abonner(String? topic) async {}

  @override
  Future<void> desabonner() async {}
}
