import 'package:covoit_campus/models/mon_trajet.dart';
import 'package:covoit_campus/screens/mes_trajets_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/trajet_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/mes_trajets_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Faux service : renvoie les pages prévues, dans l'ordre.
class FauxTrajetService implements TrajetService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  FauxTrajetService(this.reponses);

  final List<Future<PageMesTrajets> Function()> reponses;
  final pagesDemandees = <int>[];

  @override
  Future<PageMesTrajets> fetchMesTrajets({int page = 1}) {
    pagesDemandees.add(page);
    return reponses[pagesDemandees.length - 1]();
  }
}

final dans2Jours = DateTime.now().add(const Duration(days: 2));

MonTrajet trajet(
  int id, {
  String statut = MonTrajet.statutPublie,
  int places = 2,
  String depart = 'Bidart',
}) => MonTrajet(
  idTrajet: id,
  // dans deux jours : le trajet publie est « à venir »
  dateHeureDepart: dans2Jours,
  villeDepart: depart,
  villeArrivee: 'Anglet',
  placesLibres: places,
  statut: statut,
);

void main() {
  late GoRouter router;

  Future<FauxTrajetService> afficher(
    WidgetTester tester,
    List<Future<PageMesTrajets> Function()> reponses,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final service = FauxTrajetService(reponses);
    router = GoRouter(
      initialLocation: '/trajets',
      routes: [
        GoRoute(
          path: '/trajets',
          builder: (context, state) => ChangeNotifierProvider(
            create: (context) => MesTrajetsViewModel(service)..charger(),
            child: const MesTrajetsScreen(),
          ),
        ),
        GoRoute(
          path: '/trajets/:id',
          builder: (context, state) =>
              Text('detail ${state.pathParameters['id']}'),
        ),
        GoRoute(
          path: '/publier',
          builder: (context, state) => const Text('publier'),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pumpAndSettle();
    return service;
  }

  testWidgets('la liste affiche chaque trajet avec son statut (maquette 33)', (
    tester,
  ) async {
    await afficher(tester, [
      () async => PageMesTrajets(
        trajets: [
          trajet(1),
          trajet(2, places: 0, depart: 'Bayonne'),
          trajet(3, statut: MonTrajet.statutTermine, depart: 'Biarritz'),
          trajet(4, statut: MonTrajet.statutAnnule, depart: 'Pau'),
        ],
        derniere: true,
      ),
    ]);

    expect(find.text('Mes trajets'), findsOneWidget);
    expect(find.text('Bidart'), findsOneWidget);
    expect(find.text('Actif'), findsOneWidget);
    expect(find.text('2 places restantes'), findsOneWidget);
    expect(find.text('Complet'), findsOneWidget);
    // termines et annules : dans « Passés »
    expect(find.text('Terminé'), findsNothing);

    await tester.tap(find.text('Passés'));
    await tester.pumpAndSettle();

    expect(find.text('Bidart'), findsNothing);
    expect(find.text('Terminé'), findsOneWidget);
    expect(find.text('Annulé'), findsOneWidget);
  });

  testWidgets('À venir vide mais des trajets passés : message', (tester) async {
    await afficher(tester, [
      () async => PageMesTrajets(
        trajets: [trajet(1, statut: MonTrajet.statutTermine)],
        derniere: true,
      ),
    ]);

    expect(find.text("Vous n'avez aucun trajet à venir."), findsOneWidget);
    expect(find.text("Vous n'avez publié aucun trajet."), findsNothing);
  });

  testWidgets('campus, passagers confirmés et bulles (maquette 33)', (
    tester,
  ) async {
    await afficher(tester, [
      () async => PageMesTrajets(
        trajets: [
          MonTrajet(
            idTrajet: 1,
            dateHeureDepart: dans2Jours,
            villeDepart: 'Bidart',
            villeArrivee: 'Anglet',
            campusArrivee: 'Montaury',
            placesLibres: 1,
            statut: MonTrajet.statutPublie,
            nbPassagersConfirmes: 2,
            passagers: const [
              PassagerBulle(prenom: 'Sophie'),
              PassagerBulle(prenom: 'Hugo'),
            ],
          ),
        ],
        derniere: true,
      ),
    ]);

    expect(find.text('Campus Montaury'), findsOneWidget);
    expect(find.text('2 passagers confirmés'), findsOneWidget);
    expect(find.text('1 place restante'), findsOneWidget);
    // une bulle par passager, avec l'initiale quand il n'y a pas de photo
    expect(find.byType(CircleAvatar), findsNWidgets(2));
    expect(find.text('S'), findsOneWidget);
  });

  testWidgets('toucher un trajet ouvre son détail (A2)', (tester) async {
    await afficher(tester, [
      () async => PageMesTrajets(trajets: [trajet(7)], derniere: true),
    ]);

    await tester.tap(find.text('Bidart'));
    await tester.pumpAndSettle();

    expect(find.text('detail 7'), findsOneWidget);
  });

  testWidgets('la liste est rechargée après une modification, pas sinon', (
    tester,
  ) async {
    PageMesTrajets page(String depart) =>
        PageMesTrajets(trajets: [trajet(1, depart: depart)], derniere: true);
    final service = await afficher(tester, [
      () async => page('Bidart'),
      () async => page('Bayonne'),
    ]);

    await tester.tap(find.text('Bidart'));
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(service.pagesDemandees, [1]);

    await tester.tap(find.text('Bidart'));
    await tester.pumpAndSettle();
    // le detail renvoie true quand le trajet a ete modifie (TS28)
    router.pop(true);
    await tester.pumpAndSettle();
    expect(service.pagesDemandees, [1, 1]);
    expect(find.text('Bayonne'), findsOneWidget);
  });

  testWidgets('liste vide : message et bouton Publier un trajet (A1)', (
    tester,
  ) async {
    await afficher(tester, [
      () async => const PageMesTrajets(trajets: [], derniere: true),
    ]);

    expect(find.text("Vous n'avez publié aucun trajet."), findsOneWidget);
    expect(find.text('À venir'), findsOneWidget);
    expect(find.text('Passés'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Publier un trajet'));
    await tester.pumpAndSettle();
    expect(find.text('publier'), findsOneWidget);
  });

  testWidgets('erreur puis Réessayer', (tester) async {
    await afficher(tester, [
      () async => throw ApiException(null, 'Serveur injoignable.'),
      () async => PageMesTrajets(trajets: [trajet(1)], derniere: true),
    ]);

    expect(find.text('Serveur injoignable.'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Bidart'), findsOneWidget);
  });

  testWidgets('la page suivante est chargée en bas de la liste', (
    tester,
  ) async {
    final service = await afficher(tester, [
      () async => PageMesTrajets(
        trajets: [for (var i = 1; i <= 20; i++) trajet(i)],
        derniere: false,
      ),
      () async => PageMesTrajets(
        trajets: [trajet(21, depart: 'Dernier')],
        derniere: true,
      ),
    ]);

    // la liste, pas le defilement horizontal des onglets
    await tester.scrollUntilVisible(
      find.text('Dernier'),
      500,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );

    expect(service.pagesDemandees, [1, 2]);
    expect(find.text('Dernier'), findsOneWidget);
  });

  test('date courte de la maquette', () {
    final maintenant = DateTime(2026, 12, 16, 10);
    expect(
      dateCourte(DateTime(2026, 12, 16, 17, 5), maintenant),
      "Aujourd'hui • 17:05",
    );
    expect(
      dateCourte(DateTime(2026, 12, 17, 8, 30), maintenant),
      'Demain • 08:30',
    );
    expect(
      dateCourte(DateTime(2026, 12, 18, 8, 15), maintenant),
      'Ven. 18 • 08:15',
    );
  });

  test('lecture du JSON de la TS25', () {
    final t = MonTrajet.fromJson({
      'id_trajet': 4,
      'date_heure_depart': '2026-12-17T08:15:00+00:00',
      'ville_depart': 'Bidart',
      'ville_arrivee': 'Anglet',
      'nb_places_passagers_libres': 0,
      'statut_trajet': 'publié',
      'campus_depart': null,
      'campus_arrivee': 'Montaury',
      'nb_passagers_confirmes': 3,
      'passagers': [
        {'prenom': 'Sophie', 'photo_url': null},
      ],
    });

    expect(t.idTrajet, 4);
    expect(t.complet, isTrue);
    expect(t.depart, 'Bidart');
    expect(t.arrivee, 'Campus Montaury');
    expect(t.nbPassagersConfirmes, 3);
    expect(t.passagers.single.initiale, 'S');
    expect(t.dateHeureDepart, DateTime.utc(2026, 12, 17, 8, 15).toLocal());
  });
}
