import 'package:covoit_campus/models/ma_reservation.dart';
import 'package:covoit_campus/models/mon_trajet.dart';
import 'package:covoit_campus/screens/detail_reservation_screen.dart';
import 'package:covoit_campus/screens/mes_reservations.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/reservation_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/liste_a_venir_view_model.dart';
import 'package:covoit_campus/view_models/mes_reservations_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Faux service : renvoie les pages prévues, dans l'ordre.
class FauxReservationService implements ReservationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  FauxReservationService(this.reponses);

  final List<Future<PageMesReservations> Function()> reponses;
  final pagesDemandees = <int>[];

  @override
  Future<PageMesReservations> fetchMesReservations({int page = 1}) {
    pagesDemandees.add(page);
    return reponses[pagesDemandees.length - 1]();
  }
}

MaReservation reservation(
  int id, {
  String statut = MaReservation.statutAcceptee,
  bool aVenir = true,
  int places = 1,
  String depart = 'Bidart',
  String statutTrajet = MonTrajet.statutPublie,
  String? point,
}) => MaReservation(
  idReservation: id,
  statut: statut,
  nbPlaces: places,
  aVenir: aVenir,
  lieuMontee: point == null
      ? const LieuMontee(auDepart: true, adresse: 'Place de la Mairie, Bidart')
      : LieuMontee(
          auDepart: false,
          adresse: point,
          heure: DateTime(2026, 12, 22, 8, 22),
        ),
  trajet: TrajetReserve(
    idTrajet: 100 + id,
    dateHeureDepart: DateTime(2026, 12, 22, 8, 15),
    dateHeureArrivee: DateTime(2026, 12, 22, 8, 35),
    villeDepart: depart,
    villeArrivee: 'Anglet',
    campusArrivee: 'Montaury',
    statut: statutTrajet,
    prenomConducteur: 'Lucas',
  ),
);

PageMesReservations page(List<MaReservation> liste, {bool derniere = true}) =>
    PageMesReservations(reservations: liste, derniere: derniere);

void main() {
  late GoRouter router;

  Future<FauxReservationService> afficher(
    WidgetTester tester,
    List<Future<PageMesReservations> Function()> reponses,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final service = FauxReservationService(reponses);
    router = GoRouter(
      initialLocation: '/trajets',
      routes: [
        GoRoute(
          path: '/trajets',
          builder: (context, state) => ChangeNotifierProvider(
            create: (context) => MesReservationsViewModel(service)..charger(),
            child: const Scaffold(body: ListeReservations()),
          ),
        ),
        GoRoute(
          path: '/reservations/:id',
          builder: (context, state) => DetailReservationScreen(
            reservation: state.extra! as MaReservation,
          ),
          routes: [
            GoRoute(
              path: 'annuler',
              builder: (context, state) =>
                  Text('annuler ${state.pathParameters['id']}'),
            ),
          ],
        ),
        GoRoute(
          path: '/trajets/:id',
          builder: (context, state) =>
              Text('trajet ${state.pathParameters['id']}'),
        ),
        GoRoute(path: '/', builder: (context, state) => const Text('accueil')),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pumpAndSettle();
    return service;
  }

  group('MaReservation.fromJson', () {
    test('lit la réponse de GET /v1/me/reservations (TS51)', () {
      final r = MaReservation.fromJson({
        'id_reservation': 5,
        'statut_reservation': 'en attente',
        'nb_places_reservees': 2,
        'a_venir': true,
        'lieu_montee': {
          'au_depart': false,
          'adresse': 'Rond-point de la Négresse, 64200 Biarritz',
          'heure': '2026-12-22T07:22:00+00:00',
        },
        'trajet': {
          'id_trajet': 9,
          'date_heure_depart': '2026-12-22T07:15:00+00:00',
          'date_heure_arrivee': '2026-12-22T07:35:00+00:00',
          'ville_depart': 'Bidart',
          'ville_arrivee': 'Anglet',
          'campus_depart': null,
          'campus_arrivee': 'Montaury',
          'statut_trajet': 'publié',
          'conducteur': {'prenom': 'Lucas', 'photo_url': null},
        },
      });

      expect(r.idReservation, 5);
      expect(r.placesReservees, '2 places réservées');
      expect(r.annulable, isTrue);
      expect(r.lieuMontee.auDepart, isFalse);
      expect(r.lieuMontee.heure, DateTime.utc(2026, 12, 22, 7, 22).toLocal());
      expect(r.trajet.depart, 'Bidart');
      expect(r.trajet.arrivee, 'Campus Montaury');
      expect(r.trajet.prenomConducteur, 'Lucas');
      expect(r.trajet.initiale, 'L');
    });

    test('heure de passage inconnue : null', () {
      final lieu = LieuMontee.fromJson({
        'au_depart': false,
        'adresse': 'Mairie',
        'heure': null,
      });
      expect(lieu.heure, isNull);
    });

    test(
      'seules les demandes en attente ou acceptées à venir sont annulables',
      () {
        expect(reservation(1).annulable, isTrue);
        expect(
          reservation(1, statut: MaReservation.statutEnAttente).annulable,
          isTrue,
        );
        expect(
          reservation(1, statut: MaReservation.statutRefusee).annulable,
          isFalse,
        );
        expect(reservation(1, aVenir: false).annulable, isFalse);
      },
    );
  });

  testWidgets('la liste à venir affiche chaque réservation (maquette 61)', (
    tester,
  ) async {
    await afficher(tester, [
      () async => page([
        reservation(1),
        reservation(
          2,
          statut: MaReservation.statutEnAttente,
          places: 2,
          depart: 'Bayonne',
        ),
        reservation(3, aVenir: false, depart: 'Biarritz'),
      ]),
    ]);

    expect(find.text('Bidart'), findsOneWidget);
    expect(find.text('Bayonne'), findsOneWidget);
    expect(find.text('Campus Montaury'), findsNWidgets(2));
    expect(find.text('Acceptée'), findsOneWidget);
    expect(find.text('En attente'), findsOneWidget);
    expect(find.text('1 place réservée'), findsOneWidget);
    expect(find.text('2 places réservées'), findsOneWidget);
    expect(find.text('Lucas'), findsNWidgets(2));
    // la passee n'est pas dans « À venir »
    expect(find.text('Biarritz'), findsNothing);
    // pas de bouton en bas de la liste
    expect(find.text('Rechercher un trajet'), findsNothing);
  });

  testWidgets('Passés affiche les réservations passées et leur état (63)', (
    tester,
  ) async {
    await afficher(tester, [
      () async => page([
        reservation(1),
        reservation(
          2,
          aVenir: false,
          depart: 'Biarritz',
          statutTrajet: MonTrajet.statutTermine,
        ),
        reservation(
          3,
          aVenir: false,
          depart: 'Pau',
          statut: MaReservation.statutRefusee,
        ),
        reservation(
          4,
          aVenir: false,
          depart: 'Dax',
          statutTrajet: MonTrajet.statutAnnule,
        ),
      ]),
    ]);

    await tester.tap(find.text('Passés'));
    await tester.pumpAndSettle();

    expect(find.text('Bidart'), findsNothing);
    expect(find.text('Effectué'), findsOneWidget);
    expect(find.text('Refusée'), findsOneWidget);
    expect(find.text('Trajet annulé'), findsOneWidget);
  });

  testWidgets('liste courte : la page suivante est chargée toute seule', (
    tester,
  ) async {
    final service = await afficher(tester, [
      () async => page([reservation(1)], derniere: false),
      () async => page([reservation(2, aVenir: false, depart: 'Pau')]),
    ]);
    // le bas de la liste est visible sans defiler
    expect(service.pagesDemandees, [1, 2]);
    expect(find.text('Pau'), findsNothing);

    await tester.tap(find.text('Passés'));
    await tester.pumpAndSettle();

    expect(service.pagesDemandees, [1, 2]);
    expect(find.text('Pau'), findsOneWidget);
  });

  test('Passés demande la page suivante si besoin', () async {
    final service = FauxReservationService([
      () async => page([reservation(1)], derniere: false),
      () async => page([reservation(2, aVenir: false, depart: 'Pau')]),
    ]);
    final vm = MesReservationsViewModel(service);
    await vm.charger();
    expect(service.pagesDemandees, [1]);

    vm.afficherPasses(true);
    await pumpEventQueue();

    expect(service.pagesDemandees, [1, 2]);
    expect(vm.reservations.single.trajet.villeDepart, 'Pau');
  });

  test('échec de la page suivante : erreurSuite, la liste reste', () async {
    final service = FauxReservationService([
      () async => page([reservation(1)], derniere: false),
      () async => throw ApiException(null, 'Serveur injoignable.'),
    ]);
    final vm = MesReservationsViewModel(service);
    await vm.charger();
    await vm.chargerSuite();

    expect(vm.erreurSuite, isTrue);
    expect(vm.reservations, hasLength(1));
    expect(vm.etat, EtatListe.succes);
  });

  testWidgets('À venir vide mais des passées : message sans rechargement', (
    tester,
  ) async {
    final service = await afficher(tester, [
      () async =>
          page([reservation(1, aVenir: false, depart: 'Pau')], derniere: false),
    ]);

    // une passee est deja chargee : plus aucune a venir apres elle
    expect(service.pagesDemandees, [1]);
    expect(
      find.text("Vous n'avez aucune réservation à venir."),
      findsOneWidget,
    );
  });

  testWidgets('aucune réservation : message et Rechercher un trajet (A1)', (
    tester,
  ) async {
    await afficher(tester, [() async => page([])]);

    expect(find.text("Vous n'avez aucune réservation."), findsOneWidget);
    // memes boutons que l'onglet Conducteur, meme sans reservation
    expect(find.text('À venir'), findsOneWidget);
    expect(find.text('Passés'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Rechercher un trajet'));
    await tester.pumpAndSettle();
    expect(find.text('accueil'), findsOneWidget);
  });

  testWidgets('erreur puis Réessayer', (tester) async {
    await afficher(tester, [
      () async => throw ApiException(null, 'Serveur injoignable.'),
      () async => page([reservation(1)]),
    ]);

    expect(find.text('Serveur injoignable.'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Bidart'), findsOneWidget);
  });

  testWidgets('page suivante au défilement', (tester) async {
    final service = await afficher(tester, [
      () async => page([
        for (var i = 1; i <= 20; i++) reservation(i, depart: 'Ville $i'),
      ], derniere: false),
      () async => page([reservation(21, depart: 'Ville 21')]),
    ]);

    await tester.scrollUntilVisible(
      find.text('Ville 21'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();

    expect(service.pagesDemandees, [1, 2]);
    expect(find.text('Ville 21'), findsOneWidget);
  });

  testWidgets('détail : trajet, lieu de montée et Annuler (maquette 64, A2)', (
    tester,
  ) async {
    await afficher(tester, [
      () async => page([reservation(4, point: 'Rond-point de la Négresse')]),
    ]);

    await tester.tap(find.text('Bidart'));
    await tester.pumpAndSettle();

    expect(find.text('Ma réservation'), findsOneWidget);
    expect(find.text('Vous montez ici'), findsOneWidget);
    expect(find.text('Rond-point de la Négresse, vers 08:22'), findsOneWidget);
    expect(find.text('Départ à 08:15'), findsOneWidget);
    expect(find.text('Arrivée vers 08:35'), findsOneWidget);

    await tester.tap(find.text('Annuler ma réservation'));
    await tester.pumpAndSettle();
    expect(find.text('annuler 4'), findsOneWidget);
  });

  testWidgets('détail : Voir le trajet ouvre le détail du trajet', (
    tester,
  ) async {
    await afficher(tester, [
      () async => page([reservation(4)]),
    ]);

    await tester.tap(find.text('Bidart'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voir le trajet'));
    await tester.pumpAndSettle();

    expect(find.text('trajet 104'), findsOneWidget);
  });

  testWidgets('détail en attente : message et Annuler (maquette 62)', (
    tester,
  ) async {
    await afficher(tester, [
      () async => page([reservation(4, statut: MaReservation.statutEnAttente)]),
    ]);

    await tester.tap(find.text('Bidart'));
    await tester.pumpAndSettle();

    expect(
      find.text("Demande envoyée : le conducteur doit encore l'accepter."),
      findsOneWidget,
    );
    expect(find.text('Annuler ma réservation'), findsOneWidget);
  });

  testWidgets('détail refusé : pas de bouton Annuler', (tester) async {
    await afficher(tester, [
      () async => page([reservation(4, statut: MaReservation.statutRefusee)]),
    ]);

    await tester.tap(find.text('Bidart'));
    await tester.pumpAndSettle();

    expect(find.textContaining('a refusé votre demande'), findsOneWidget);
    expect(find.text('Annuler ma réservation'), findsNothing);
  });
}
