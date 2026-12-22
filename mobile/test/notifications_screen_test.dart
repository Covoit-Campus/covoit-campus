import 'dart:convert';

import 'package:covoit_campus/models/notification_membre.dart';
import 'package:covoit_campus/screens/notifications_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/notification_service.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/notifications_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

/// Faux service : renvoie les pages prévues, dans l'ordre.
class FauxNotificationService implements NotificationService {
  FauxNotificationService(this.reponses);

  final List<Future<PageNotifications> Function()> reponses;
  final pagesDemandees = <int>[];

  @override
  Future<PageNotifications> fetchNotifications({int page = 1}) {
    pagesDemandees.add(page);
    return reponses[pagesDemandees.length - 1]();
  }
}

/// Jeton en mémoire (pas de stockage sécurisé dans les tests).
class FauxTokenStorage implements TokenStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<String?> read() async => 'abc';
}

final maintenant = DateTime(2026, 12, 22, 10, 0);

NotificationMembre notif(
  int id,
  String titre, {
  bool lue = false,
  DateTime? date,
}) => NotificationMembre(
  id: id,
  titre: titre,
  contenu: 'Lucas a accepté votre demande pour le trajet de demain.',
  estLue: lue,
  dateEnvoi: date ?? maintenant.subtract(const Duration(minutes: 5)),
);

Future<PageNotifications> Function() page(
  List<NotificationMembre> liste, {
  bool derniere = true,
}) =>
    () async => PageNotifications(notifications: liste, derniere: derniere);

void main() {
  Future<void> afficher(
    WidgetTester tester,
    FauxNotificationService service,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ChangeNotifierProvider(
          create: (_) => NotificationsViewModel(service)..charger(),
          child: NotificationsScreen(maintenant: () => maintenant),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('les non lues sont en gras, les lues non', (tester) async {
    await afficher(
      tester,
      FauxNotificationService([
        page([
          notif(1, 'Demande acceptée'),
          notif(2, 'Trajet annulé', lue: true, date: DateTime(2026, 12, 18)),
        ]),
      ]),
    );

    final nouvelle = tester.widget<Text>(find.text('Demande acceptée'));
    final ancienne = tester.widget<Text>(find.text('Trajet annulé'));
    expect(nouvelle.style?.fontWeight, FontWeight.bold);
    expect(ancienne.style?.fontWeight, isNot(FontWeight.bold));
    expect(find.text('Il y a 5 min'), findsOneWidget);
    expect(find.text('18/12'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Nouvelle notification')),
      findsOneWidget,
    );
  });

  testWidgets('message quand il n y a aucune notification', (tester) async {
    await afficher(tester, FauxNotificationService([page([])]));

    expect(find.text("Vous n'avez aucune notification."), findsOneWidget);
  });

  testWidgets('erreur puis réessayer', (tester) async {
    final service = FauxNotificationService([
      () async => throw ApiException(null, 'Serveur injoignable.'),
      page([notif(1, 'Demande acceptée')]),
    ]);
    await afficher(tester, service);

    expect(find.text('Serveur injoignable.'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(find.text('Demande acceptée'), findsOneWidget);
    expect(service.pagesDemandees, [1, 1]);
  });

  testWidgets('la page suivante se charge en bas de la liste', (tester) async {
    final service = FauxNotificationService([
      page([
        for (var i = 1; i <= 20; i++) notif(i, 'Notification $i'),
      ], derniere: false),
      page([notif(21, 'Notification 21')]),
    ]);
    await afficher(tester, service);

    await tester.scrollUntilVisible(find.text('Notification 21'), 300);

    expect(service.pagesDemandees, [1, 2]);
  });

  test('quand affiche une date lisible', () {
    expect(quand(maintenant, maintenant), "À l'instant");
    expect(
      quand(maintenant.subtract(const Duration(hours: 2)), maintenant),
      'Il y a 2 h',
    );
    expect(quand(DateTime(2026, 12, 21, 23), maintenant), 'Hier');
    expect(quand(DateTime(2026, 12, 3, 9), maintenant), '03/12');
  });

  test('le service lit la réponse de GET /v1/notifications', () async {
    final client = ApiClient(
      tokenStorage: FauxTokenStorage(),
      httpClient: MockClient((request) async {
        expect(request.url.path, '/api/v1/notifications');
        expect(request.url.queryParameters['page'], '2');
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id_notification': 7,
                'titre': 'Demande acceptée',
                'contenu': 'Lucas a accepté votre demande.',
                'est_lue': false,
                'date_envoie': '2026-12-21T09:30:00+00:00',
                'est_message': false,
              },
            ],
            'meta': {'current_page': 2, 'last_page': 2, 'non_lues': 1},
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
      baseUrl: 'http://test/api',
    );

    final resultat = await NotificationService(client)
        .fetchNotifications(page: 2);

    expect(resultat.derniere, isTrue);
    expect(resultat.notifications.single.titre, 'Demande acceptée');
    expect(resultat.notifications.single.estLue, isFalse);
    expect(
      resultat.notifications.single.dateEnvoi,
      DateTime.utc(2026, 12, 21, 9, 30).toLocal(),
    );
  });
}
