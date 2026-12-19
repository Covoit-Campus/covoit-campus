import 'dart:convert';

import 'package:covoit_campus/screens/publier_trajet_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/itineraire_service.dart';
import 'package:covoit_campus/services/profil_service.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/services/trajet_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/publier_trajet_view_model.dart';
import 'package:covoit_campus/widgets/champ_adresse.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

/// Publication d'un trajet (TS24).
void main() {
  late List<http.Request> requetes;
  late ApiClient client;

  /// Mercredi 16 décembre 2026, 10 h.
  final maintenant = DateTime(2026, 12, 16, 10);

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    requetes = [];
  });

  http.Response json(Object corps, int statut) => http.Response(
    jsonEncode(corps),
    statut,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  const voiture = {
    'plaque_immatriculation': 'GH-789-IJ',
    'marque': 'Renault',
    'modele': 'Clio',
    'nb_places': 5,
  };

  /// Faux backend. [voitures] : véhicules du membre ; [publication] :
  /// réponse à POST /v1/trajets.
  PublierTrajetViewModel creerVm({
    List<Map<String, Object>> voitures = const [voiture],
    http.Response Function()? publication,
  }) {
    client = ApiClient(
      tokenStorage: TokenStorage(),
      baseUrl: 'http://api.test/api',
      httpClient: MockClient((requete) async {
        requetes.add(requete);
        return switch (requete.url.path) {
          '/api/v1/me' => json({
            'data': {
              'id_utilisateur': 1,
              'nom': 'TEST',
              'prenom': 'Utilisateur',
              'email_universitaire': 'test@etud.univ-pau.fr',
              'type_membre': 'étudiant',
              'voitures': voitures,
            },
          }, 200),
          '/api/v1/campus' => json({
            'data': [
              {
                'id_campus': 2,
                'nom_campus': 'Montaury',
                'adresse_campus': '2 allée du Parc Montaury, 64600 Anglet',
                'latitude': 43.47,
                'longitude': -1.51,
                'universite': 'UPPA',
              },
              {
                'id_campus': 1,
                'nom_campus': 'Nive',
                'adresse_campus': '8 allée des Platanes, 64100 Bayonne',
                'latitude': 43.49,
                'longitude': -1.47,
                'universite': 'UPPA',
              },
            ],
          }, 200),
          '/api/v1/adresses' => json({
            'data': [
              {
                'libelle': 'Place des Basques 64100 Bayonne',
                'ville': 'Bayonne',
                'code_postal': '64100',
                'latitude': 43.4925,
                'longitude': -1.4765,
              },
            ],
          }, 200),
          '/api/v1/itineraires' => json({
            'data': {
              'distance_km': 5.3,
              'duree_estimee_minutes': 12,
              'points_rendez_vous': [],
              'trace': [
                [43.49, -1.47],
                [43.47, -1.51],
              ],
            },
          }, 200),
          '/api/v1/trajets' =>
            publication?.call() ??
                json({
                  'data': {'id_trajet': 42},
                }, 201),
          _ => json({'message': 'Introuvable'}, 404),
        };
      }),
    );
    return PublierTrajetViewModel(
      profils: ProfilService(client),
      itineraires: ItineraireService(client),
      trajets: TrajetService(client),
      horloge: () => maintenant,
    );
  }

  Future<void> ouvrir(WidgetTester tester, PublierTrajetViewModel vm) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/publier',
      routes: [
        GoRoute(
          path: '/publier',
          builder: (context, state) => Provider<ApiClient>.value(
            value: client,
            child: ChangeNotifierProvider.value(
              value: vm,
              child: const PublierTrajetScreen(avecFondDeCarte: false),
            ),
          ),
        ),
        GoRoute(
          path: '/trajets',
          builder: (context, state) =>
              Scaffold(body: Text('Mes trajets ${state.uri.query}')),
        ),
        GoRoute(
          path: '/devenir-conducteur',
          builder: (context, state) =>
              const Scaffold(body: Text('Écran devenir conducteur')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await vm.charger();
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pumpAndSettle();
  }

  Future<void> toucher(WidgetTester tester, Finder cible) async {
    await tester.ensureVisible(cible);
    await tester.pumpAndSettle();
    await tester.tap(cible);
    await tester.pumpAndSettle();
  }

  /// Premier champ d'adresse de l'étape (départ ou destination).
  Finder champ() => find.byType(TextField).first;

  /// Touche le champ, qui propose les campus, puis choisit [campus].
  Future<void> choisirCampus(WidgetTester tester, String campus) async {
    await toucher(tester, champ());
    await toucher(tester, find.text(campus));
  }

  /// Remplit les cinq étapes : Campus Nive vers Campus Montaury, à 13 h 45.
  Future<void> remplir(WidgetTester tester) async {
    await choisirCampus(tester, 'Campus Nive');
    await toucher(tester, find.text('Définir ce départ'));
    await choisirCampus(tester, 'Campus Montaury');
    await toucher(tester, find.text('Définir cette destination'));
    await toucher(tester, find.text('Valider la date'));
    await toucher(tester, find.text('13:45'));
    await toucher(tester, find.text("Valider l'heure"));
    await toucher(tester, find.text('Valider'));
  }

  group('Validation du formulaire', () {
    testWidgets('chaque étape refuse un champ vide ou incorrect', (
      tester,
    ) async {
      await ouvrir(tester, creerVm());
      expect(find.text('Étape 1/5'), findsOneWidget);
      expect(find.text('Départ'), findsOneWidget);

      // départ vide
      await toucher(tester, find.text('Définir ce départ'));
      expect(find.text('Choisissez une adresse de départ.'), findsOneWidget);
      expect(find.text('Étape 1/5'), findsOneWidget);

      // arrivée identique au départ
      await choisirCampus(tester, 'Campus Nive');
      await toucher(tester, find.text('Définir ce départ'));
      expect(find.text('Étape 2/5'), findsOneWidget);
      expect(find.text('Destination'), findsOneWidget);
      await toucher(tester, find.text('Définir cette destination'));
      expect(
        find.text('Choisissez une adresse de destination.'),
        findsOneWidget,
      );
      await choisirCampus(tester, 'Campus Nive');
      await toucher(tester, find.text('Définir cette destination'));
      expect(
        find.text("L'arrivée doit être différente du départ."),
        findsOneWidget,
      );

      await toucher(tester, find.byTooltip("Effacer l'adresse"));
      await choisirCampus(tester, 'Campus Montaury');
      await toucher(tester, find.text('Définir cette destination'));
      expect(find.text('Date'), findsOneWidget);

      // bouton juste sous le calendrier, pas colle en bas de l'ecran
      final valider = find.widgetWithText(FilledButton, 'Valider la date');
      expect(tester.getBottomLeft(valider).dy, lessThan(800 - 100));
      await toucher(tester, valider);

      // aucune heure choisie, puis une heure déjà passée aujourd'hui
      await toucher(tester, find.text("Valider l'heure"));
      expect(find.text("Choisissez une heure d'arrivée."), findsOneWidget);
      await toucher(tester, find.text('08:00'));
      await toucher(tester, find.text("Valider l'heure"));
      expect(
        find.text('Pour arriver à cette heure, il faudrait déjà être parti.'),
        findsOneWidget,
      );

      await toucher(tester, find.text('13:45'));
      await toucher(tester, find.text("Valider l'heure"));
      expect(find.text('Étape 5/5'), findsOneWidget);

      // 5 places dans la voiture : 4 passagers au plus
      expect(find.text('3'), findsOneWidget);
      await toucher(tester, find.byTooltip('Une place de plus'));
      expect(find.text('4'), findsOneWidget);
      final plus = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.add),
      );
      expect(plus.onPressed, isNull);
      // seule la duree du trajet a ete demandee, rien n'est publie
      expect(requetes.where((r) => r.url.path == '/api/v1/trajets'), isEmpty);
    });

    testWidgets('la flèche revient à l’étape précédente', (tester) async {
      await ouvrir(tester, creerVm());
      await choisirCampus(tester, 'Campus Nive');
      await toucher(tester, find.text('Définir ce départ'));
      await toucher(tester, find.byTooltip('Étape précédente'));
      expect(find.text('Étape 1/5'), findsOneWidget);
      // le départ choisi est gardé
      expect(find.text('Campus Nive'), findsOneWidget);
    });

    testWidgets('« Annuler » vide le formulaire (A3)', (tester) async {
      await ouvrir(tester, creerVm());
      await choisirCampus(tester, 'Campus Nive');
      await toucher(tester, find.text('Annuler'));
      await toucher(tester, find.text('Abandonner'));

      expect(find.text('Étape 1/5'), findsOneWidget);
      expect(find.text('Campus Nive'), findsNothing);
      expect(tester.widget<TextField>(champ()).controller!.text, isEmpty);
    });
  });

  testWidgets('parcours complet jusqu’à la confirmation', (tester) async {
    await ouvrir(tester, creerVm());
    await remplir(tester);

    // maquette 28 : vérification avec OSRM
    expect(find.text('Campus Nive (départ)'), findsOneWidget);
    expect(find.text('Campus Montaury (arrivée)'), findsOneWidget);
    expect(find.textContaining('5,3 km • 12 min'), findsOneWidget);
    await toucher(tester, find.text('Continuer'));

    // maquette 29 : récapitulatif
    expect(find.text('3 places dispo.'), findsOneWidget);
    expect(find.text('Renault Clio (GH-789-IJ)'), findsOneWidget);
    await toucher(tester, find.text('Publier le trajet'));

    expect(find.text('Trajet publié !'), findsOneWidget);
    final envoi = requetes.singleWhere(
      (r) => r.method == 'POST' && r.url.path == '/api/v1/trajets',
    );
    final corps = jsonDecode(envoi.body) as Map<String, dynamic>;
    expect(corps['adresse_depart'], '8 allée des Platanes, 64100 Bayonne');
    expect(corps['ville_depart'], 'Bayonne');
    expect(corps['id_campus_depart'], 1);
    expect(corps['id_campus_arrivee'], 2);
    expect(corps['plaque_immatriculation'], 'GH-789-IJ');
    expect(corps['nb_places_passagers_proposees'], 3);
    // arrivee visee 13 h 45 : depart 13 h 45 - 12 min de trajet - 5 min de
    // marge, envoye en UTC
    final depart = DateTime.parse(corps['date_heure_depart'] as String);
    expect(depart.isUtc, isTrue);
    expect(depart.toLocal(), DateTime(2026, 12, 16, 13, 28));

    await toucher(tester, find.text('Voir mes trajets'));
    expect(find.text('Mes trajets publie=42'), findsOneWidget);
  });

  testWidgets('adresse de l’IGN et point de rendez-vous', (tester) async {
    await ouvrir(tester, creerVm());

    // départ : une adresse trouvée par GET /v1/adresses
    await tester.enterText(champ(), 'place des basques');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await toucher(tester, find.text('Place des Basques'));

    // point de rendez-vous : un campus, dans le champ ajoute
    await toucher(tester, find.text('Ajouter un point de rendez-vous'));
    expect(find.text('POINT DE RENDEZ-VOUS 1'), findsOneWidget);
    await toucher(tester, find.byType(TextField).at(1));
    await toucher(tester, find.text('Campus Montaury'));
    expect(find.byType(ChampAdresse), findsNWidgets(2));
    await toucher(tester, find.text('Définir ce départ'));

    await choisirCampus(tester, 'Campus Nive');
    await toucher(tester, find.text('Définir cette destination'));
    await toucher(tester, find.text('Valider la date'));
    await toucher(tester, find.text('13:45'));
    await toucher(tester, find.text("Valider l'heure"));
    await toucher(tester, find.text('Valider'));
    await toucher(tester, find.text('Continuer'));
    await toucher(tester, find.text('Publier le trajet'));

    final envoi = requetes.singleWhere(
      (r) => r.method == 'POST' && r.url.path == '/api/v1/trajets',
    );
    final corps = jsonDecode(envoi.body) as Map<String, dynamic>;
    expect(corps['adresse_depart'], 'Place des Basques 64100 Bayonne');
    expect(corps['ville_depart'], 'Bayonne');
    expect(corps.containsKey('id_campus_depart'), isFalse);
    expect(corps['points_rendez_vous'], [
      {
        'adresse_point': '2 allée du Parc Montaury, 64600 Anglet',
        'latitude_point': 43.47,
        'longitude_point': -1.51,
      },
    ]);
  });

  group('Heure du cours', () {
    testWidgets('vers un campus : heure d’arrivée, départ calculé', (
      tester,
    ) async {
      await ouvrir(tester, creerVm());
      await choisirCampus(tester, 'Campus Nive');
      await toucher(tester, find.text('Définir ce départ'));
      await choisirCampus(tester, 'Campus Montaury');
      await toucher(tester, find.text('Définir cette destination'));
      await toucher(tester, find.text('Valider la date'));

      expect(
        find.text('À quelle heure voulez-vous arriver au campus ?'),
        findsOneWidget,
      );
      expect(find.text('Heures de début de cours'), findsOneWidget);
      await toucher(tester, find.text('08:00'));
      await toucher(tester, find.text('13:45'));
      // 12 min de trajet (faux OSRM) et 5 min de marge
      expect(
        find.text(
          'Départ conseillé à 13:28 : 12 min de trajet et 5 min de '
          'marge.',
        ),
        findsOneWidget,
      );

      expect(
        find.text(
          'Vous partez à 13:28 : arrivée entre 13:40 et 13:45, à l’heure '
          'même avec des bouchons.',
        ),
        findsOneWidget,
      );

      // le conducteur connait ses bouchons : il decale son depart, le
      // depart conseille ne bouge pas
      await toucher(tester, find.text('5 min plus tôt'));
      expect(find.textContaining('Départ conseillé à 13:28'), findsOneWidget);
      expect(
        find.text(
          'Vous partez à 13:23 : arrivée entre 13:35 et 13:40, soit 5 à 10 '
          'min avant le cours.',
        ),
        findsOneWidget,
      );
      await toucher(tester, find.text('5 min plus tard'));
      await toucher(tester, find.text('5 min plus tard'));
      // 13:33 + 12 min = 13:45 pile : pas plus tard, risque de retard
      expect(find.textContaining('Départ conseillé à 13:28'), findsOneWidget);
      expect(
        find.textContaining('Vous partez à 13:33 : arrivée entre 13:45 et'),
        findsOneWidget,
      );
      expect(
        find.textContaining('vous risquez d’arriver après'),
        findsOneWidget,
      );
      final plusTard = tester.widget<TextButton>(
        find.widgetWithText(TextButton, '5 min plus tard'),
      );
      expect(plusTard.onPressed, isNull);
    });

    test('marge plus grande aux heures de pointe', () {
      final jour = DateTime(2026, 12, 17);
      int marge(int h, int m, int duree) => PublierTrajetViewModel.margePour(
        DateTime(jour.year, jour.month, jour.day, h, m),
        duree,
      );
      // 10 min + 20 % du trajet aux heures de pointe, 5 min sinon
      expect(marge(8, 0, 20), 14);
      expect(marge(8, 30, 40), 18);
      expect(marge(14, 0, 20), 5);
      expect(marge(17, 15, 12), 12);
      expect(marge(19, 0, 20), 5);
    });

    testWidgets('depuis un campus : heure de départ, fins de cours', (
      tester,
    ) async {
      final vm = creerVm();
      await ouvrir(tester, vm);
      await choisirCampus(tester, 'Campus Montaury');
      await toucher(tester, find.text('Définir ce départ'));
      await tester.enterText(champ(), 'place des basques');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      await toucher(tester, find.text('Place des Basques'));
      await toucher(tester, find.text('Définir cette destination'));
      await toucher(tester, find.text('Valider la date'));

      expect(
        find.text('À quelle heure partez-vous du campus ?'),
        findsOneWidget,
      );
      expect(find.text('Heures de fin de cours'), findsOneWidget);
      await toucher(tester, find.text('17:15'));
      expect(vm.dateHeureDepart, DateTime(2026, 12, 16, 17, 15));
      expect(find.textContaining('Départ conseillé'), findsNothing);
      // le soir aussi : 12 min de trajet + 12 min de bouchons
      expect(
        find.text(
          'Arrivée estimée vers 17:39 : 12 min de trajet et 12 min de '
          'marge (heure de pointe).',
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('point de rendez-vous ajouté puis vide ou retiré', (
    tester,
  ) async {
    await ouvrir(tester, creerVm());
    await choisirCampus(tester, 'Campus Nive');

    // un point ajoute mais pas rempli bloque l'etape
    await toucher(tester, find.text('Ajouter un point de rendez-vous'));
    await toucher(tester, find.text('Définir ce départ'));
    expect(
      find.text(
        'Choisissez une adresse dans les suggestions ou retirez ce point.',
      ),
      findsOneWidget,
    );
    expect(find.text('Étape 1/5'), findsOneWidget);

    // retire, on peut passer a la destination
    await toucher(tester, find.byTooltip('Retirer le point de rendez-vous 1'));
    expect(find.byType(ChampAdresse), findsOneWidget);
    await toucher(tester, find.text('Définir ce départ'));
    expect(find.text('Étape 2/5'), findsOneWidget);
  });

  testWidgets('pas plus de 5 points de rendez-vous', (tester) async {
    await ouvrir(tester, creerVm());
    for (var i = 0; i < PublierTrajetViewModel.pointsMax; i++) {
      await toucher(tester, find.text('Ajouter un point de rendez-vous'));
    }
    expect(find.byType(ChampAdresse), findsNWidgets(6));
    expect(find.text('Ajouter un point de rendez-vous'), findsNothing);
  });

  testWidgets('créneau déjà pris : publication refusée (A5)', (tester) async {
    await ouvrir(
      tester,
      creerVm(
        publication: () => json({
          'message': 'Vous avez déjà publié un trajet sur ce créneau.',
        }, 409),
      ),
    );
    await remplir(tester);
    await toucher(tester, find.text('Continuer'));
    await toucher(tester, find.text('Publier le trajet'));

    expect(find.text('Publication impossible'), findsOneWidget);
    expect(
      find.text('Vous avez déjà publié un trajet sur ce créneau.'),
      findsOneWidget,
    );
    await toucher(tester, find.text("Modifier l'heure de départ"));
    expect(find.text('Étape 4/5'), findsOneWidget);
  });

  testWidgets('erreur 422 affichée sous sa ligne', (tester) async {
    await ouvrir(
      tester,
      creerVm(
        publication: () => json({
          'message': 'Données invalides.',
          'errors': {
            'nb_places_passagers_proposees': [
              'Votre véhicule permet de proposer au plus 2 places.',
            ],
          },
        }, 422),
      ),
    );
    await remplir(tester);
    await toucher(tester, find.text('Continuer'));
    await toucher(tester, find.text('Publier le trajet'));

    expect(
      find.text('Votre véhicule permet de proposer au plus 2 places.'),
      findsOneWidget,
    );
    expect(find.text('Trajet publié !'), findsNothing);
  });

  testWidgets('sans véhicule : renvoi vers « Devenir conducteur »', (
    tester,
  ) async {
    await ouvrir(tester, creerVm(voitures: const []));

    expect(
      find.text('Ajoutez votre véhicule pour publier un trajet.'),
      findsOneWidget,
    );
    await toucher(tester, find.text('Devenir conducteur'));
    expect(find.text('Écran devenir conducteur'), findsOneWidget);
  });
}
