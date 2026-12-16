import 'package:covoit_campus/models/trajet_detail.dart';
import 'package:covoit_campus/screens/detail_trajet_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/trajet_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/detail_trajet_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

/// Faux service : renvoie les réponses prévues, dans l'ordre.
class FauxTrajetService implements TrajetService {
  FauxTrajetService(this.reponses, this.reponsesPassagers);

  final List<Future<TrajetDetail> Function()> reponses;
  final List<Future<List<PassagerTrajet>> Function()> reponsesPassagers;
  final idsDemandes = <int>[];
  int appelsPassagers = 0;

  @override
  Future<TrajetDetail> fetchTrajet(int id) {
    idsDemandes.add(id);
    return reponses[idsDemandes.length - 1]();
  }

  @override
  Future<List<PassagerTrajet>> fetchPassagers(int id) =>
      reponsesPassagers[appelsPassagers++]();

  // les autres methodes du service ne servent pas ici
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Trajet 1 du seeder de démo : Bidart -> Campus Montaury, 1 point de
/// rendez-vous, 2 places réservées sur 3.
TrajetDetail trajetDemo({
  bool estConducteur = false,
  String statut = TrajetDetail.statutPublie,
  int placesLibres = 1,
  String? plaque,
}) => TrajetDetail(
  idTrajet: 1,
  statut: statut,
  dateHeureDepart: DateTime(2026, 12, 17, 8, 15),
  dateHeureArrivee: DateTime(2026, 12, 17, 8, 35),
  depart: const LieuTrajet(
    adresse: '1 place de la Mairie, 64210 Bidart',
    ville: 'Bidart',
    position: LatLng(43.437, -1.592),
  ),
  arrivee: const LieuTrajet(
    adresse: 'Campus de Montaury, 64600 Anglet',
    ville: 'Anglet',
    position: LatLng(43.479, -1.509),
    campus: 'Montaury',
  ),
  distanceKm: 14,
  dureeMinutes: 20,
  placesProposees: 3,
  placesLibres: placesLibres,
  pointsRendezVous: [
    PointRendezVous(
      ordre: 1,
      adresse: 'Rond-point de la Négresse, 64200 Biarritz',
      position: const LatLng(43.46, -1.55),
      heurePassage: DateTime(2026, 12, 17, 8, 22),
    ),
  ],
  conducteur: const ConducteurTrajet(prenom: 'Lucas', nom: 'MARTIN'),
  voiture: VoitureTrajet(
    marque: 'Peugeot',
    modele: '208',
    couleur: 'Blanc',
    vignetteCritair: '1',
    plaque: plaque,
  ),
  estConducteur: estConducteur,
);

/// Sophie et Hugo, acceptés sur le trajet 1 du seeder.
const sophieEtHugo = [
  PassagerTrajet(
    idReservation: 1,
    prenom: 'Sophie',
    nom: 'GUERIN',
    nbPlaces: 1,
    adresseRendezVous: 'Rond-point de la Négresse, 64200 Biarritz',
  ),
  PassagerTrajet(idReservation: 2, prenom: 'Hugo', nom: 'BERNARD', nbPlaces: 1),
];

void main() {
  Future<FauxTrajetService> afficher(
    WidgetTester tester,
    List<Future<TrajetDetail> Function()> reponses, {
    List<Future<List<PassagerTrajet>> Function()> passagers = const [],
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final service = FauxTrajetService(reponses, passagers);
    GoRoute sousRoute(String path) =>
        GoRoute(path: path, builder: (context, state) => Text('ecran $path'));

    final router = GoRouter(
      initialLocation: '/trajets/1',
      routes: [
        GoRoute(
          path: '/trajets',
          builder: (context, state) => const Text('mes trajets'),
        ),
        GoRoute(
          path: '/trajets/:id',
          builder: (context, state) => ChangeNotifierProvider(
            create: (context) => DetailTrajetViewModel(
              service,
              int.parse(state.pathParameters['id']!),
            )..charger(),
            // pas de telechargement de tuiles pendant les tests
            child: const DetailTrajetScreen(avecFondDeCarte: false),
          ),
          routes: [
            for (final path in [
              'itineraire',
              'modifier',
              'annuler',
              'passagers',
              'reserver',
              'demandes',
            ])
              sousRoute(path),
          ],
        ),
        GoRoute(
          path: '/vehicules/:plaque',
          builder: (context, state) =>
              Text('vehicule ${state.pathParameters['plaque']}'),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pumpAndSettle();
    return service;
  }

  Future<void> toucher(WidgetTester tester, String texte) async {
    // remonte en haut de la liste : un bloc sorti de l'ecran (ex. la carte)
    // n'est plus construit et ne serait pas trouve
    final liste = find.byType(Scrollable);
    if (liste.evaluate().isNotEmpty) {
      tester.state<ScrollableState>(liste.first).position.jumpTo(0);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text(texte));
    // laisse la liste defiler avant de toucher, sinon le tap part sous la
    // barre du bas
    await tester.pumpAndSettle();
    await tester.tap(find.text(texte));
    await tester.pumpAndSettle();
  }

  testWidgets('vu par un membre : horaires, conducteur, véhicule et places '
      '(maquette 55)', (tester) async {
    final service = await afficher(tester, [() async => trajetDemo()]);

    expect(service.idsDemandes, [1]);
    // la liste des passagers est reservee au conducteur
    expect(service.appelsPassagers, 0);
    expect(find.text('Détail du trajet'), findsOneWidget);
    expect(find.text('Jeudi 17 décembre'), findsOneWidget);
    expect(find.text('08:15 • Bidart'), findsOneWidget);
    expect(find.text('08:22 • Rendez-vous 1'), findsOneWidget);
    expect(
      find.text('Rond-point de la Négresse, 64200 Biarritz'),
      findsOneWidget,
    );
    expect(find.text('08:35 • Campus Montaury'), findsOneWidget);
    expect(find.text('20 min • 14 km'), findsOneWidget);
    expect(find.text('Lucas M.'), findsOneWidget);
    expect(find.text('Peugeot 208 (Blanc)'), findsOneWidget);
    expect(find.text("Crit'Air 1"), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text("Voir l'itinéraire"), findsOneWidget);
    expect(find.text('Réserver ce trajet'), findsOneWidget);

    // pas d'actions du conducteur
    expect(find.text('PASSAGERS CONFIRMÉS'), findsNothing);
    expect(find.text('Voir les passagers'), findsNothing);
    expect(find.text('Demandes de réservation'), findsNothing);
    expect(find.text('Modifier le trajet'), findsNothing);
    expect(find.text('Annuler le trajet'), findsNothing);
  });

  testWidgets('vu par le conducteur : même écran avec ses passagers, les '
      'demandes et ses actions', (tester) async {
    final service = await afficher(
      tester,
      [() async => trajetDemo(estConducteur: true, plaque: 'AB-123-CD')],
      passagers: [() async => sophieEtHugo],
    );

    expect(service.appelsPassagers, 1);
    expect(find.text('Mon trajet'), findsOneWidget);
    expect(find.text('Actif'), findsOneWidget);
    // memes blocs que la vue membre
    expect(find.text("Voir l'itinéraire"), findsOneWidget);
    expect(find.text('08:15 • Bidart'), findsOneWidget);
    expect(find.text('Peugeot 208 (Blanc)'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    // ce qui change pour le conducteur
    expect(find.text('PASSAGERS CONFIRMÉS'), findsOneWidget);
    expect(find.text('Sophie G.'), findsOneWidget);
    expect(
      find.text('1 place • RDV Rond-point de la Négresse, 64200 Biarritz'),
      findsOneWidget,
    );
    expect(find.text('Hugo B.'), findsOneWidget);
    expect(find.text('1 place • monte au départ'), findsOneWidget);
    expect(find.text('Contacter'), findsNWidgets(2));
    expect(find.text('Voir les passagers'), findsOneWidget);
    expect(find.text('Demandes de réservation'), findsOneWidget);
    expect(find.text('Modifier le trajet'), findsOneWidget);
    expect(find.text('Annuler le trajet'), findsOneWidget);
    expect(find.text('Lucas M.'), findsNothing);
    expect(find.text('Réserver ce trajet'), findsNothing);
  });

  testWidgets('conducteur sans passager confirmé', (tester) async {
    await afficher(
      tester,
      [() async => trajetDemo(estConducteur: true, placesLibres: 3)],
      passagers: [() async => const <PassagerTrajet>[]],
    );

    expect(
      find.text("Aucun passager confirmé pour l'instant."),
      findsOneWidget,
    );
  });

  testWidgets('passagers en erreur : le trajet reste affiché et on peut '
      'réessayer', (tester) async {
    final service = await afficher(
      tester,
      [() async => trajetDemo(estConducteur: true)],
      passagers: [
        () async => throw ApiException(null, 'Serveur injoignable.'),
        () async => sophieEtHugo,
      ],
    );

    expect(find.text('Impossible de charger les passagers.'), findsOneWidget);
    expect(find.text('08:15 • Bidart'), findsOneWidget);

    await toucher(tester, 'Réessayer');
    expect(service.appelsPassagers, 2);
    expect(find.text('Sophie G.'), findsOneWidget);
  });

  testWidgets('chaque bouton ouvre sa route nommée', (tester) async {
    await afficher(
      tester,
      [() async => trajetDemo(estConducteur: true, plaque: 'AB-123-CD')],
      passagers: [() async => sophieEtHugo],
    );

    for (final (bouton, ecran) in [
      ('Voir les passagers', 'ecran passagers'),
      ("Voir l'itinéraire", 'ecran itineraire'),
      ('Demandes de réservation', 'ecran demandes'),
      ('Modifier le trajet', 'ecran modifier'),
      ('Annuler le trajet', 'ecran annuler'),
      ('Peugeot 208 (Blanc)', 'vehicule AB-123-CD'),
    ]) {
      await toucher(tester, bouton);
      expect(find.text(ecran), findsOneWidget, reason: bouton);
      // retour au detail
      final contexte = tester.element(find.text(ecran));
      GoRouter.of(contexte).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets("un membre ouvre l'itinéraire et la réservation", (tester) async {
    await afficher(tester, [() async => trajetDemo()]);

    await toucher(tester, "Voir l'itinéraire");
    expect(find.text('ecran itineraire'), findsOneWidget);
    GoRouter.of(tester.element(find.text('ecran itineraire'))).pop();
    await tester.pumpAndSettle();

    await toucher(tester, 'Réserver ce trajet');
    expect(find.text('ecran reserver'), findsOneWidget);
  });

  testWidgets("sans plaque, la carte du véhicule ne s'ouvre pas", (
    tester,
  ) async {
    await afficher(tester, [() async => trajetDemo()]);

    expect(find.byIcon(Icons.chevron_right), findsNothing);
    await toucher(tester, 'Peugeot 208 (Blanc)');
    expect(find.text('Détail du trajet'), findsOneWidget);
  });

  testWidgets('trajet annulé : bandeau et aucune action (A1)', (tester) async {
    await afficher(
      tester,
      [
        () async =>
            trajetDemo(estConducteur: true, statut: TrajetDetail.statutAnnule),
      ],
      passagers: [() async => const <PassagerTrajet>[]],
    );

    expect(find.text('Ce trajet a été annulé.'), findsOneWidget);
    expect(find.text('Annulé'), findsOneWidget);
    expect(find.text('Demandes de réservation'), findsNothing);
    expect(find.text('Modifier le trajet'), findsNothing);
    expect(find.text('Annuler le trajet'), findsNothing);
  });

  testWidgets('trajet complet : pas de bouton « Réserver ce trajet »', (
    tester,
  ) async {
    await afficher(tester, [() async => trajetDemo(placesLibres: 0)]);

    expect(
      find.text("Ce trajet est complet : il n'y a plus de place libre."),
      findsOneWidget,
    );
    expect(find.text('0 / 3'), findsOneWidget);
    expect(find.text('Réserver ce trajet'), findsNothing);
  });

  testWidgets('trajet introuvable : message et retour, sans « Réessayer » '
      '(A1)', (tester) async {
    await afficher(tester, [
      () async => throw ApiException(404, 'Ressource introuvable.'),
    ]);

    expect(find.text(DetailTrajetViewModel.messageIntrouvable), findsOneWidget);
    expect(find.text('Réessayer'), findsNothing);

    await toucher(tester, 'Retour');
    expect(find.text('mes trajets'), findsOneWidget);
  });

  testWidgets('erreur puis « Réessayer » affiche le trajet', (tester) async {
    final service = await afficher(tester, [
      () async => throw ApiException(null, 'Serveur injoignable.'),
      () async => trajetDemo(),
    ]);

    expect(find.text('Serveur injoignable.'), findsOneWidget);
    await toucher(tester, 'Réessayer');

    expect(service.idsDemandes, [1, 1]);
    expect(find.text('Lucas M.'), findsOneWidget);
  });

  test('lecture du JSON de la TS33', () {
    final t = TrajetDetail.fromJson({
      'id_trajet': 5,
      'statut_trajet': 'publié',
      'date_heure_depart': '2026-12-22T07:45:00+00:00',
      'date_heure_arrivee': '2026-12-22T07:57:00+00:00',
      'depart': {
        'adresse': '12 rue Thiers, 64100 Bayonne',
        'ville': 'Bayonne',
        'latitude': 43.492556,
        'longitude': -1.4747,
        'campus': null,
      },
      'arrivee': {
        'adresse': 'Campus de Montaury, 64600 Anglet',
        'ville': 'Anglet',
        'latitude': 43.479521,
        'longitude': -1.509437,
        'campus': 'Montaury',
      },
      'distance_km': 6,
      'duree_estimee_minutes': 12,
      'nb_places_passagers_proposees': 3,
      'nb_places_passagers_libres': 3,
      'nb_arrets': 1,
      'points_rendez_vous': [
        {
          'id_point_rdv': 2,
          'ordre_passage': 1,
          'adresse': 'Gare de Bayonne',
          'latitude': 43.4964,
          'longitude': -1.4704,
          'heure_passage': '2026-12-22T07:51:00+00:00',
        },
      ],
      'conducteur': {
        'id_utilisateur': 1,
        'prenom': 'Utilisateur',
        'nom': 'TEST',
        'photo_url': null,
      },
      // sans la plaque : le membre n'est ni conducteur ni passager accepte
      'voiture': {
        'marque': 'Peugeot',
        'modele': '208',
        'couleur': 'Blanche',
        'nb_places': 5,
        'vignette_critair': 1,
        'photo_url_voiture': null,
      },
      'est_conducteur': false,
    });

    expect(t.idTrajet, 5);
    expect(t.publie, isTrue);
    expect(
      t.dateHeureDepart,
      DateTime.parse('2026-12-22T07:45:00+00:00').toLocal(),
    );
    expect(t.depart.nom, 'Bayonne');
    expect(t.arrivee.nom, 'Campus Montaury');
    expect(t.distanceKm, 6);
    expect(t.pointsRendezVous.single.adresse, 'Gare de Bayonne');
    expect(t.pointsRendezVous.single.heurePassage, isNotNull);
    expect(t.conducteur.nomCourt, 'Utilisateur T.');
    expect(t.voiture.plaque, isNull);
    expect(t.voiture.vignetteCritair, '1');
    expect(t.voiture.nom, 'Peugeot 208 (Blanche)');
    expect(t.placesReservees, 0);
    expect(t.estConducteur, isFalse);
  });

  test('lecture du JSON de la TS37', () {
    final sophie = PassagerTrajet.fromJson({
      'id_reservation': 1,
      'id_passager': 3,
      'prenom': 'Sophie',
      'nom': 'GUERIN',
      'photo_url': null,
      'nb_places_reservees': 1,
      'point_rendez_vous': {
        'ordre_passage': 1,
        'adresse_point': 'Rond-point de la Négresse, 64200 Biarritz',
        'heure_passage': '2026-12-17T08:22:00+00:00',
      },
      'note': null,
    });
    final hugo = PassagerTrajet.fromJson({
      'id_reservation': 2,
      'id_passager': 4,
      'prenom': 'Hugo',
      'nom': 'BERNARD',
      'photo_url': null,
      'nb_places_reservees': 2,
      'point_rendez_vous': null,
      'note': null,
    });

    expect(sophie.nomCourt, 'Sophie G.');
    expect(
      sophie.adresseRendezVous,
      'Rond-point de la Négresse, 64200 Biarritz',
    );
    expect(hugo.nbPlaces, 2);
    expect(hugo.adresseRendezVous, isNull);
  });

  test('distance, durée et date comme sur les maquettes', () {
    expect(distanceEtDuree(trajetDemo()), '14 km • 20 min');
    expect(distanceEtDuree(trajetDemo(), dureeDabord: true), '20 min • 14 km');
    expect(dateLongue(DateTime(2026, 12, 19, 8)), 'Samedi 19 décembre');
  });
}
