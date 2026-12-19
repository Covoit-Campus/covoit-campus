import 'package:covoit_campus/models/itineraire_trajet.dart';
import 'package:covoit_campus/models/trajet_detail.dart';
import 'package:covoit_campus/screens/itineraire_trajet_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/trajet_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/itineraire_trajet_view_model.dart';
import 'package:covoit_campus/widgets/carte_trajet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

/// Faux service : renvoie les réponses prévues, dans l'ordre.
class FauxTrajetService implements TrajetService {
  FauxTrajetService(this.reponses);

  final List<Future<ItineraireTrajet> Function()> reponses;
  final idsDemandes = <int>[];

  @override
  Future<ItineraireTrajet> fetchItineraire(int id) {
    idsDemandes.add(id);
    return reponses[idsDemandes.length - 1]();
  }

  // les autres methodes du service ne servent pas ici
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const bidart = LatLng(43.4359, -1.5913);
const montaury = LatLng(43.4795, -1.5094);
const negresse = LatLng(43.4647, -1.5464);

/// Trajet 1 du seeder de démo : Bidart -> Campus Montaury par la Négresse.
ItineraireTrajet itineraireDemo({
  bool avecArret = true,
  bool avecTrace = true,
}) => ItineraireTrajet(
  idTrajet: 1,
  statut: TrajetDetail.statutPublie,
  dateHeureDepart: DateTime(2026, 12, 17, 8, 15),
  dateHeureArrivee: DateTime(2026, 12, 17, 8, 35),
  distanceKm: 14,
  dureeMinutes: 20,
  depart: const LieuTrajet(
    adresse: 'Place de la Mairie, 64210 Bidart',
    ville: 'Bidart',
    position: bidart,
  ),
  arrivee: const LieuTrajet(
    adresse: '2 allée du Parc Montaury, 64600 Anglet',
    ville: 'Anglet',
    position: montaury,
    campus: 'Montaury',
  ),
  pointsRendezVous: [
    if (avecArret)
      PointRendezVous(
        ordre: 1,
        adresse: 'Rond-point de la Négresse, 64200 Biarritz',
        position: negresse,
        heurePassage: DateTime(2026, 12, 17, 8, 22),
      ),
  ],
  trace: avecTrace ? const [bidart, negresse, montaury] : null,
  messageTrace: avecTrace
      ? null
      : "Le calcul d'itinéraire est momentanément indisponible. "
            'Réessayez dans quelques minutes.',
);

void main() {
  Future<FauxTrajetService> afficher(
    WidgetTester tester,
    List<Future<ItineraireTrajet> Function()> reponses,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final service = FauxTrajetService(reponses);
    final router = GoRouter(
      initialLocation: '/trajets/1/itineraire',
      routes: [
        GoRoute(
          path: '/trajets',
          builder: (context, state) => const Text('mes trajets'),
        ),
        GoRoute(
          path: '/trajets/:id/itineraire',
          builder: (context, state) => ChangeNotifierProvider(
            create: (context) => ItineraireTrajetViewModel(
              service,
              int.parse(state.pathParameters['id']!),
            )..charger(),
            // pas de telechargement de tuiles pendant les tests
            child: const ItineraireTrajetScreen(avecFondDeCarte: false),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pumpAndSettle();
    return service;
  }

  testWidgets('carte avec le tracé, étapes, distance et durée (maquette 83)', (
    tester,
  ) async {
    final service = await afficher(tester, [() async => itineraireDemo()]);

    expect(service.idsDemandes, [1]);
    expect(find.text('Itinéraire du trajet'), findsOneWidget);

    // carte : trace, depart, arrivee et point numerote
    expect(find.byType(CarteTrajet), findsOneWidget);
    expect(find.byType(PolylineLayer), findsOneWidget);
    expect(find.byKey(const Key('marqueur-depart')), findsOneWidget);
    expect(find.byKey(const Key('marqueur-rdv-1')), findsOneWidget);
    expect(find.byKey(const Key('marqueur-arrivee')), findsOneWidget);

    // etapes avec leurs heures
    expect(find.text('Départ : Bidart'), findsOneWidget);
    expect(find.text('Place de la Mairie, 64210 Bidart'), findsOneWidget);
    expect(find.text('08:15'), findsOneWidget);
    expect(
      find.text(
        'Point de rendez-vous : Rond-point de la Négresse, 64200 Biarritz',
      ),
      findsOneWidget,
    );
    expect(find.text('Des passagers peuvent monter ici'), findsOneWidget);
    expect(find.text('08:22'), findsOneWidget);
    expect(find.text('Arrivée : Campus Montaury'), findsOneWidget);
    expect(find.text('08:35'), findsOneWidget);

    // encart distance et duree
    expect(find.text('14 km'), findsOneWidget);
    expect(find.text('20 min estimées'), findsOneWidget);
    expect(find.text('Itinéraire direct, sans arrêt'), findsNothing);
  });

  testWidgets('sans arrêt : itinéraire direct (A1)', (tester) async {
    await afficher(tester, [() async => itineraireDemo(avecArret: false)]);

    expect(find.text('Itinéraire direct, sans arrêt'), findsOneWidget);
    expect(find.textContaining('Point de rendez-vous :'), findsNothing);
    expect(find.byKey(const Key('marqueur-rdv-1')), findsNothing);
    expect(find.text('Départ : Bidart'), findsOneWidget);
    expect(find.text('Arrivée : Campus Montaury'), findsOneWidget);
  });

  testWidgets('sans tracé : message et étapes en texte (E1)', (tester) async {
    await afficher(tester, [() async => itineraireDemo(avecTrace: false)]);

    expect(find.byType(CarteTrajet), findsNothing);
    expect(find.textContaining('momentanément indisponible'), findsOneWidget);
    expect(
      find.text('Les étapes du trajet restent affichées ci-dessous.'),
      findsOneWidget,
    );
    // les infos du trajet restent la
    expect(find.text('Départ : Bidart'), findsOneWidget);
    expect(find.text('08:22'), findsOneWidget);
    expect(find.text('14 km'), findsOneWidget);
  });

  testWidgets('erreur de chargement puis « Réessayer »', (tester) async {
    final service = await afficher(tester, [
      () async => throw ApiException(null, 'Serveur injoignable.'),
      () async => itineraireDemo(),
    ]);

    expect(find.text('Serveur injoignable.'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(service.idsDemandes, [1, 1]);
    expect(find.byType(CarteTrajet), findsOneWidget);
  });

  testWidgets('trajet introuvable : message et retour', (tester) async {
    await afficher(tester, [
      () async => throw ApiException(404, 'Ressource introuvable.'),
    ]);

    expect(
      find.text(ItineraireTrajetViewModel.messageIntrouvable),
      findsOneWidget,
    );
    expect(find.text('Réessayer'), findsNothing);

    await tester.tap(find.text('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('mes trajets'), findsOneWidget);
  });

  test('lecture du JSON de la TS35', () {
    final avecTrace = ItineraireTrajet.fromJson({
      'id_trajet': 1,
      'statut_trajet': 'publié',
      'date_heure_depart': '2026-12-17T08:15:00+00:00',
      'date_heure_arrivee': '2026-12-17T08:35:00+00:00',
      'distance_km': 14,
      'duree_estimee_minutes': 20,
      'depart': {
        'adresse': 'Place de la Mairie, 64210 Bidart',
        'ville': 'Bidart',
        'latitude': 43.4359,
        'longitude': -1.5913,
        'campus': null,
      },
      'arrivee': {
        'adresse': '2 allée du Parc Montaury, 64600 Anglet',
        'ville': 'Anglet',
        'latitude': 43.479521,
        'longitude': -1.509437,
        'campus': 'Montaury',
      },
      'points_rendez_vous': [
        {
          'ordre_passage': 1,
          'adresse': 'Rond-point de la Négresse, 64200 Biarritz',
          'latitude': 43.4647,
          'longitude': -1.5464,
          'heure_passage': '2026-12-17T08:22:00+00:00',
        },
      ],
      'trace': [
        [43.4359, -1.5913],
        [43.4647, -1.5464],
        [43.479521, -1.509437],
      ],
      'message_trace': null,
    });

    expect(avecTrace.trace, hasLength(3));
    // trace en [latitude, longitude]
    expect(avecTrace.trace!.first, const LatLng(43.4359, -1.5913));
    expect(avecTrace.arrivee.nom, 'Campus Montaury');
    expect(avecTrace.pointsRendezVous.single.ordre, 1);
    expect(avecTrace.direct, isFalse);
    expect(avecTrace.messageTrace, isNull);

    final sansTrace = ItineraireTrajet.fromJson({
      'id_trajet': 3,
      'statut_trajet': 'publié',
      'date_heure_depart': '2026-12-17T08:15:00+00:00',
      'date_heure_arrivee': '2026-12-17T08:35:00+00:00',
      'distance_km': 6.4,
      'duree_estimee_minutes': 65,
      'depart': {
        'adresse': 'a',
        'ville': 'Biarritz',
        'latitude': 43.48,
        'longitude': -1.55,
        'campus': null,
      },
      'arrivee': {
        'adresse': 'b',
        'ville': 'Anglet',
        'latitude': 43.47,
        'longitude': -1.5,
        'campus': null,
      },
      'points_rendez_vous': [],
      'trace': null,
      'message_trace': 'Aucun itinéraire routier ne relie ces points.',
    });

    expect(sansTrace.trace, isNull);
    expect(sansTrace.direct, isTrue);
    expect(sansTrace.messageTrace, isNotNull);
    expect(sansTrace.texteDistance, '6,4 km');
    expect(sansTrace.texteDuree, '1 h 05');
  });
}
