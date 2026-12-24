import 'dart:async';
import 'dart:convert';

import 'package:covoit_campus/models/ma_reservation.dart';
import 'package:covoit_campus/models/trajet_detail.dart';
import 'package:covoit_campus/screens/mes_trajets_screen.dart';
import 'package:covoit_campus/screens/reserver_trajet_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/reservation_service.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/services/trajet_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/mes_reservations_view_model.dart';
import 'package:covoit_campus/view_models/mes_trajets_view_model.dart';
import 'package:covoit_campus/view_models/reserver_trajet_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'detail_trajet_screen_test.dart' show trajetDemo;

const negresse = 'Rond-point de la Négresse, 64200 Biarritz';

/// Trajet de démo avec le numéro de son point de rendez-vous.
TrajetDetail trajet({int placesLibres = 3, bool avecPoint = true}) {
  final demo = trajetDemo(placesLibres: placesLibres);
  final point = demo.pointsRendezVous.single;
  return TrajetDetail(
    idTrajet: demo.idTrajet,
    statut: demo.statut,
    dateHeureDepart: demo.dateHeureDepart,
    dateHeureArrivee: demo.dateHeureArrivee,
    depart: demo.depart,
    arrivee: demo.arrivee,
    distanceKm: demo.distanceKm,
    dureeMinutes: demo.dureeMinutes,
    placesProposees: demo.placesProposees,
    placesLibres: demo.placesLibres,
    pointsRendezVous: [
      if (avecPoint)
        PointRendezVous(
          id: 12,
          ordre: point.ordre,
          adresse: point.adresse,
          position: point.position,
          heurePassage: point.heurePassage,
        ),
    ],
    conducteur: demo.conducteur,
    voiture: demo.voiture,
    estConducteur: false,
  );
}

MaReservation demande(int places) => MaReservation(
  idReservation: 7,
  statut: MaReservation.statutEnAttente,
  nbPlaces: places,
  aVenir: true,
  lieuMontee: const LieuMontee(auDepart: true, adresse: 'Bidart'),
  trajet: TrajetReserve(
    idTrajet: 1,
    dateHeureDepart: DateTime(2026, 12, 17, 8, 15),
    dateHeureArrivee: DateTime(2026, 12, 17, 8, 35),
    villeDepart: 'Bidart',
    villeArrivee: 'Anglet',
    campusArrivee: 'Montaury',
    statut: TrajetDetail.statutPublie,
    prenomConducteur: 'Lucas',
  ),
);

/// Faux service : garde les demandes envoyées.
class FauxReservationService implements ReservationService {
  FauxReservationService({this.erreur, this.attente});

  ApiException? erreur;
  final Completer<void>? attente;
  final demandes = <(int, int, int?)>[];
  int chargements = 0;

  @override
  Future<MaReservation> reserver(
    int idTrajet, {
    required int places,
    int? idPoint,
  }) async {
    demandes.add((idTrajet, places, idPoint));
    await attente?.future;
    if (erreur case final e?) throw e;
    return demande(places);
  }

  @override
  Future<PageMesReservations> fetchMesReservations({int page = 1}) async {
    chargements++;
    return PageMesReservations(
      reservations: [if (demandes.isNotEmpty) demande(1)],
      derniere: true,
    );
  }
}

/// Faux service : renvoie le trajet relu après un refus.
class FauxTrajetService implements TrajetService {
  FauxTrajetService(this.relu);

  final TrajetDetail relu;
  int lectures = 0;

  @override
  Future<TrajetDetail> fetchTrajet(int id) async {
    lectures++;
    return relu;
  }

  @override
  Future<PageMesTrajets> fetchMesTrajets({int page = 1}) async =>
      const PageMesTrajets(trajets: [], derniere: true);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<FauxReservationService> afficher(
    WidgetTester tester, {
    TrajetDetail? ouvert,
    TrajetDetail? relu,
    FauxReservationService? service,
    VoidCallback? onReserve,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final reservations = service ?? FauxReservationService();
    final router = GoRouter(
      initialLocation: '/trajets/1',
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('accueil')),
        GoRoute(
          path: '/trajets',
          builder: (context, state) => Text('mes trajets ${state.uri.query}'),
        ),
        GoRoute(
          path: '/trajets/:id',
          builder: (context, state) => const Text('detail'),
          routes: [
            GoRoute(
              path: 'reserver',
              builder: (context, state) => ChangeNotifierProvider(
                create: (context) => ReserverTrajetViewModel(
                  reservations,
                  FauxTrajetService(relu ?? trajet()),
                  ouvert ?? trajet(),
                  onReserve: onReserve,
                ),
                child: const ReserverTrajetScreen(),
              ),
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    router.push('/trajets/1/reserver');
    await tester.pumpAndSettle();
    return reservations;
  }

  final confirmer = find.widgetWithText(
    FilledButton,
    'Confirmer la réservation',
  );
  final ajouter = find.widgetWithIcon(IconButton, Icons.add);
  final retirer = find.widgetWithIcon(IconButton, Icons.remove);

  bool actif(WidgetTester tester, Finder bouton) =>
      tester.widget<ButtonStyleButton>(bouton).onPressed != null;
  bool actifIcone(WidgetTester tester, Finder bouton) =>
      tester.widget<IconButton>(bouton).onPressed != null;

  testWidgets('récapitulatif, 1 place et le départ par défaut (maquette 58)', (
    tester,
  ) async {
    final service = await afficher(tester);

    expect(find.text('Récapitulatif'), findsOneWidget);
    expect(find.text('Bidart'), findsOneWidget);
    expect(find.text('Campus Montaury'), findsOneWidget);
    expect(find.textContaining('Départ à 08:15'), findsOneWidget);
    expect(find.text('Lucas M.'), findsOneWidget);
    expect(find.text('Conducteur • Peugeot 208'), findsOneWidget);
    expect(find.text('08:15 • Au départ'), findsOneWidget);
    expect(find.text('08:22 • Point de rendez-vous 1'), findsOneWidget);
    expect(actifIcone(tester, retirer), isFalse);

    await tester.tap(confirmer);
    await tester.pumpAndSettle();

    expect(service.demandes, [(1, 1, null)]);
  });

  testWidgets(
    'places et point choisis, puis « Demande envoyée » (maquette 59)',
    (tester) async {
      var prevenu = 0;
      final service = await afficher(tester, onReserve: () => prevenu++);

      await tester.tap(ajouter);
      await tester.pump();
      await tester.tap(find.text(negresse));
      await tester.pump();
      await tester.tap(confirmer);
      await tester.pumpAndSettle();

      expect(service.demandes, [(1, 2, 12)]);
      expect(prevenu, 1);
      expect(find.text('Demande envoyée !'), findsOneWidget);
      expect(find.textContaining('transmise à Lucas M.'), findsOneWidget);
      expect(find.textContaining('• 2 places'), findsOneWidget);
      expect(find.text('En attente'), findsOneWidget);

      await tester.tap(find.text('Voir mes réservations'));
      await tester.pumpAndSettle();
      expect(find.text('mes trajets reserve=7'), findsOneWidget);
    },
  );

  testWidgets("retour à l'accueil après la demande", (tester) async {
    await afficher(tester);

    await tester.tap(confirmer);
    await tester.pumpAndSettle();
    await tester.tap(find.text("Retour à l'accueil"));
    await tester.pumpAndSettle();

    expect(find.text('accueil'), findsOneWidget);
  });

  testWidgets('au plus les places libres', (tester) async {
    await afficher(tester, ouvert: trajet(placesLibres: 2));

    await tester.tap(ajouter);
    await tester.pump();

    expect(find.text('2'), findsOneWidget);
    expect(actifIcone(tester, ajouter), isFalse);
    expect(actifIcone(tester, retirer), isTrue);
  });

  testWidgets('sans point de rendez-vous : pas de lieu à choisir', (
    tester,
  ) async {
    await afficher(tester, ouvert: trajet(avecPoint: false));

    expect(find.text('Où montez-vous ?'), findsNothing);
  });

  testWidgets('places insuffisantes (A2) : il faut réduire la demande', (
    tester,
  ) async {
    const message =
        "Il ne reste qu'une place libre : réduisez votre demande ou "
        'choisissez un autre trajet.';
    final service = await afficher(
      tester,
      relu: trajet(placesLibres: 1),
      service: FauxReservationService(erreur: ApiException(409, message)),
    );

    await tester.tap(ajouter);
    await tester.pump();
    await tester.tap(confirmer);
    await tester.pumpAndSettle();

    expect(find.text('Places insuffisantes'), findsOneWidget);
    expect(find.text(message), findsOneWidget);
    expect(actif(tester, confirmer), isFalse);

    // une place de moins : la demande peut repartir
    service.erreur = null;
    await tester.tap(retirer);
    await tester.pump();
    expect(find.text('Places insuffisantes'), findsNothing);
    await tester.tap(confirmer);
    await tester.pumpAndSettle();

    expect(service.demandes, [(1, 2, null), (1, 1, null)]);
    expect(find.text('Demande envoyée !'), findsOneWidget);
  });

  for (final message in [
    'Vous avez déjà une demande en cours sur ce trajet.',
    'Ce trajet est annulé, il ne peut plus être réservé.',
  ]) {
    testWidgets('refus 409 : « $message »', (tester) async {
      await afficher(
        tester,
        service: FauxReservationService(erreur: ApiException(409, message)),
      );

      await tester.tap(confirmer);
      await tester.pumpAndSettle();

      expect(find.text(message), findsOneWidget);
      expect(find.text('Places insuffisantes'), findsNothing);
      expect(find.text('Récapitulatif'), findsOneWidget);
    });
  }

  testWidgets("un double appui n'envoie qu'une demande", (tester) async {
    final attente = Completer<void>();
    final service = await afficher(
      tester,
      service: FauxReservationService(attente: attente),
    );

    await tester.tap(confirmer);
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    attente.complete();
    await tester.pumpAndSettle();

    expect(service.demandes, hasLength(1));
  });

  testWidgets("renoncer ferme l'écran sans rien envoyer (A1)", (tester) async {
    final service = await afficher(tester);

    await tester.tap(ajouter);
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(service.demandes, isEmpty);
    expect(find.text('detail'), findsOneWidget);
  });

  testWidgets('Mes trajets : onglet Passager, rechargé à chaque demande', (
    tester,
  ) async {
    final service = FauxReservationService();
    final nouvelleDemande = ValueNotifier(0);
    addTearDown(nouvelleDemande.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (context) =>
                MesTrajetsViewModel(FauxTrajetService(trajet()))..charger(),
          ),
          ChangeNotifierProvider(
            create: (context) => MesReservationsViewModel(
              service,
              nouvelleDemande: nouvelleDemande,
            )..charger(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const MesTrajetsScreen(vientDeReserver: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Vous n'avez aucune réservation."), findsOneWidget);

    await service.reserver(1, places: 1);
    nouvelleDemande.value++;
    await tester.pumpAndSettle();

    expect(service.chargements, 2);
    expect(find.text('1 place réservée'), findsOneWidget);
  });

  test('POST /v1/trajets/{id}/reservations', () async {
    late http.Request envoyee;
    final service = ReservationService(
      ApiClient(
        tokenStorage: _FauxTokenStorage(),
        baseUrl: 'http://test/api',
        httpClient: MockClient((requete) async {
          envoyee = requete;
          return http.Response(
            jsonEncode({
              'data': {
                'id_reservation': 5,
                'statut_reservation': 'en attente',
                'nb_places_reservees': 2,
                'a_venir': true,
                'lieu_montee': {
                  'au_depart': false,
                  'adresse': 'Gare de Bayonne',
                  'heure': '2026-12-26T17:35:00+00:00',
                },
                'trajet': {
                  'id_trajet': 2,
                  'statut_trajet': 'publie',
                  'date_heure_depart': '2026-12-26T17:30:00+00:00',
                  'date_heure_arrivee': '2026-12-26T17:45:00+00:00',
                  'ville_depart': 'Anglet',
                  'ville_arrivee': 'Bayonne',
                  'conducteur': {'prenom': 'Lucas'},
                },
              },
            }),
            201,
          );
        }),
      ),
    );

    final reservation = await service.reserver(2, places: 2, idPoint: 12);

    expect(envoyee.method, 'POST');
    expect(envoyee.url.path, '/api/v1/trajets/2/reservations');
    expect(jsonDecode(envoyee.body), {
      'nb_places_reservees': 2,
      'id_point_rdv': 12,
    });
    expect(reservation.idReservation, 5);
    expect(reservation.lieuMontee.adresse, 'Gare de Bayonne');
  });
}

class _FauxTokenStorage implements TokenStorage {
  @override
  Future<String?> read() async => 'jeton';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
