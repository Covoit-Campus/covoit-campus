import 'dart:convert';

import 'package:covoit_campus/models/adresse.dart';
import 'package:covoit_campus/models/trajet_detail.dart';
import 'package:covoit_campus/screens/detail_trajet_screen.dart';
import 'package:covoit_campus/screens/modifier_trajet_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/itineraire_service.dart';
import 'package:covoit_campus/services/profil_service.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/services/trajet_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/detail_trajet_view_model.dart';
import 'package:covoit_campus/view_models/modifier_trajet_view_model.dart';
import 'package:covoit_campus/widgets/carte_trajet.dart';
import 'package:covoit_campus/widgets/champ_adresse.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

/// Modification d'un trajet (TS28).
void main() {
  /// Après-demain à 08:15, heure du téléphone.
  final depart = DateTime.now()
      .add(const Duration(days: 2))
      .copyWith(hour: 8, minute: 15, second: 0, millisecond: 0, microsecond: 0);

  late ApiClient client;

  /// Corps des PATCH et nombre d'aperçus reçus par le faux serveur.
  late List<Map<String, dynamic>> modifications;
  late List<Map<String, dynamic>> apercus;
  late http.Response Function() reponseModification;
  late http.Response Function() reponseApercu;

  http.Response json(Object corps, [int statut = 200]) => http.Response(
    jsonEncode(corps),
    statut,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  /// Bidart -> Montaury, 1 point, 2 places réservées sur 3.
  Map<String, dynamic> trajetJson({DateTime? date}) => {
    'id_trajet': 1,
    'statut_trajet': 'publié',
    'date_heure_depart': (date ?? depart).toUtc().toIso8601String(),
    'date_heure_arrivee': (date ?? depart)
        .add(const Duration(minutes: 20))
        .toUtc()
        .toIso8601String(),
    'depart': {
      'adresse': '1 place de la Mairie 64210 Bidart',
      'ville': 'Bidart',
      'latitude': 43.437,
      'longitude': -1.592,
      'campus': null,
    },
    'arrivee': {
      'adresse': 'Campus de Montaury, 64600 Anglet',
      'ville': 'Anglet',
      'latitude': 43.479,
      'longitude': -1.509,
      'campus': 'Montaury',
    },
    'distance_km': 14,
    'duree_estimee_minutes': 20,
    'nb_places_passagers_proposees': 3,
    'nb_places_passagers_libres': 1,
    'points_rendez_vous': [
      {
        'id_point_rdv': 7,
        'ordre_passage': 1,
        'adresse': 'Rond-point de la Négresse',
        'latitude': 43.46,
        'longitude': -1.55,
        'heure_passage': null,
      },
    ],
    'conducteur': {'prenom': 'Lucas', 'nom': 'MARTIN', 'photo_url': null},
    'voiture': {
      'plaque_immatriculation': 'AB-123-CD',
      'marque': 'Peugeot',
      'modele': '208',
      'couleur': 'Blanche',
      'nb_places': 5,
      'vignette_critair': 1,
    },
    'est_conducteur': true,
  };

  Map<String, Object> voiture(String plaque, String modele, int places) => {
    'plaque_immatriculation': plaque,
    'marque': 'Peugeot',
    'modele': modele,
    'nb_places': places,
  };

  const basques = Adresse(
    libelle: 'Place des Basques 64100 Bayonne',
    ville: 'Bayonne',
    codePostal: '64100',
    latitude: 43.49,
    longitude: -1.47,
  );

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    modifications = [];
    apercus = [];
    reponseModification = () => json({'data': trajetJson()});
    reponseApercu = () => json({
      'data': {
        'distance_km': 15.2,
        'duree_estimee_minutes': 30,
        'trace': [
          [43.49, -1.47],
          [43.479, -1.509],
        ],
      },
    });
    client = ApiClient(
      tokenStorage: TokenStorage(),
      baseUrl: 'http://api.test/api',
      httpClient: MockClient((requete) async {
        switch ('${requete.method} ${requete.url.path}') {
          case 'PATCH /api/v1/trajets/1':
            modifications.add(jsonDecode(requete.body) as Map<String, dynamic>);
            return reponseModification();
          case 'POST /api/v1/itineraires':
            apercus.add(jsonDecode(requete.body) as Map<String, dynamic>);
            return reponseApercu();
          case 'GET /api/v1/trajets/1':
            return json({'data': trajetJson()});
          case 'GET /api/v1/trajets/1/passagers' || 'GET /api/v1/campus':
            return json({'data': <Object>[]});
          case 'GET /api/v1/adresses':
            return json({
              'data': [
                {
                  'libelle': basques.libelle,
                  'ville': basques.ville,
                  'code_postal': basques.codePostal,
                  'latitude': basques.latitude,
                  'longitude': basques.longitude,
                },
              ],
            });
          case 'GET /api/v1/me':
            return json({
              'data': {
                'id_utilisateur': 1,
                'nom': 'MARTIN',
                'prenom': 'Lucas',
                'email_universitaire': 'l@etud.univ-pau.fr',
                'type_membre': 'étudiant',
                'voitures': [
                  voiture('AB-123-CD', '208', 5),
                  voiture('EF-456-GH', '108', 3),
                ],
              },
            });
          default:
            return json({}, 404);
        }
      }),
    );
  });

  ModifierTrajetViewModel creerVm([TrajetDetail? trajet]) =>
      ModifierTrajetViewModel(
        TrajetService(client),
        ProfilService(client),
        ItineraireService(client),
        trajet ?? TrajetDetail.fromJson(trajetJson()),
      );

  group('ViewModel', () {
    test("n'envoie que l'heure modifiée, en UTC, sans aperçu", () async {
      final vm = creerVm();
      expect(vm.aDesModifications, isFalse);

      vm.changerHeure(9, 30);
      expect(await vm.enregistrer(), isTrue);

      expect(modifications.single, {
        'date_heure_depart': depart
            .copyWith(hour: 9, minute: 30)
            .toUtc()
            .toIso8601String(),
      });
      expect(apercus, isEmpty);
    });

    test(
      'un nouveau départ est envoyé en entier et demande un aperçu',
      () async {
        final vm = creerVm()..changerDepart(basques);
        await pumpEventQueue();

        expect(vm.apercu!.dureeMinutes, 30);
        expect(apercus.single['latitude_depart'], 43.49);

        await vm.enregistrer();
        expect(modifications.single, {
          'adresse_depart': basques.libelle,
          'ville_depart': 'Bayonne',
          'latitude_depart': 43.49,
          'longitude_depart': -1.47,
          'id_campus_depart': null,
        });
      },
    );

    test('un point gardé renvoie son numéro, un point ajouté non', () async {
      final vm = creerVm()..ajouterPoint();
      vm.changerPoint(vm.points.last, basques);
      await vm.enregistrer();

      final points = modifications.single['points_rendez_vous'] as List;
      expect(points, hasLength(2));
      expect((points.first as Map)['id_point_rdv'], 7);
      expect((points.last as Map).containsKey('id_point_rdv'), isFalse);
    });

    test('saisies refusées sans appeler le serveur (A2, A3)', () async {
      final vm = creerVm()
        ..changerArrivee(null)
        ..changerDate(DateTime.now().subtract(const Duration(days: 1)))
        ..changerPlaces(1);

      expect(await vm.enregistrer(), isFalse);
      expect(
        vm.erreur(ModifierTrajetViewModel.champArrivee),
        ModifierTrajetViewModel.messageSuggestion,
      );
      expect(
        vm.erreur(ModifierTrajetViewModel.champDate),
        ModifierTrajetViewModel.messageDatePassee,
      );
      expect(
        vm.erreur(ModifierTrajetViewModel.champPlaces),
        contains('2 places sont déjà réservées'),
      );
      expect(modifications, isEmpty);
    });

    test('une voiture plus petite limite les places', () async {
      final vm = creerVm();
      await vm.chargerVehicules();
      expect(vm.placesMax, 4);

      vm.changerVehicule('EF-456-GH');
      expect(vm.placesMax, 2);
      expect(vm.places, 2);
    });

    test(
      '422 : chaque message sous son champ, les autres en général',
      () async {
        reponseModification = () => json({
          'message': 'Les données envoyées sont invalides.',
          'errors': {
            'latitude_depart': ['Coordonnées GPS invalides.'],
            'points_rendez_vous.0.adresse_point': ['Adresse obligatoire.'],
            'itineraire': ['Aucun itinéraire routier ne relie ces points.'],
          },
        }, 422);
        final vm = creerVm()..changerPlaces(4);

        expect(await vm.enregistrer(), isFalse);
        expect(
          vm.erreur(ModifierTrajetViewModel.champDepart),
          'Coordonnées GPS invalides.',
        );
        expect(
          vm.erreur(ModifierTrajetViewModel.champPoint(0)),
          'Adresse obligatoire.',
        );
        expect(
          vm.erreurGenerale,
          'Aucun itinéraire routier ne relie ces points.',
        );
      },
    );

    test("aperçu en panne : message, et l'envoi reste possible", () async {
      reponseApercu = () => json({'message': 'Calcul indisponible.'}, 503);
      final vm = creerVm()..changerDepart(basques);
      await pumpEventQueue();

      expect(vm.erreurApercu, 'Calcul indisponible.');
      expect(await vm.enregistrer(), isTrue);
    });
  });

  group('écran', () {
    /// Détail du trajet, puis formulaire ouvert avec « Modifier le trajet ».
    Future<void> ouvrir(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/trajets/1',
        routes: [
          GoRoute(
            path: '/trajets/:id',
            builder: (context, state) => ChangeNotifierProvider(
              create: (context) =>
                  DetailTrajetViewModel(TrajetService(client), 1)..charger(),
              child: const DetailTrajetScreen(avecFondDeCarte: false),
            ),
            routes: [
              GoRoute(
                path: 'modifier',
                builder: (context, state) => ChangeNotifierProvider(
                  create: (context) =>
                      creerVm(state.extra! as TrajetDetail)..chargerVehicules(),
                  child: const ModifierTrajetScreen(avecFondDeCarte: false),
                ),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        Provider<ApiClient>.value(
          value: client,
          child: MaterialApp.router(
            theme: AppTheme.light,
            locale: const Locale('fr'),
            supportedLocales: const [Locale('fr')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier le trajet'));
      await tester.pumpAndSettle();
    }

    Future<void> toucher(WidgetTester tester, Finder cible) async {
      await tester.ensureVisible(cible);
      await tester.pumpAndSettle();
      await tester.tap(cible);
      await tester.pumpAndSettle();
    }

    Future<void> choisirPlaces(
      WidgetTester tester,
      String avant,
      String apres,
    ) async {
      await toucher(tester, find.text(avant));
      await tester.tap(find.text(apres).last);
      await tester.pumpAndSettle();
    }

    final enregistrer = find.text('Enregistrer les modifications');

    testWidgets('pré-rempli avec le trajet', (tester) async {
      await ouvrir(tester);

      expect(find.text('1 place de la Mairie 64210 Bidart'), findsOneWidget);
      expect(find.text('Campus Montaury'), findsOneWidget);
      expect(find.text(dateLongue(depart)), findsOneWidget);
      expect(find.text('08:15'), findsOneWidget);
      expect(find.text('3 places'), findsOneWidget);
      expect(find.text('Peugeot 208 • AB-123-CD'), findsOneWidget);
      expect(find.text('Rond-point de la Négresse'), findsOneWidget);
      expect(
        find.textContaining('2 places sont réservées sur ce trajet'),
        findsOneWidget,
      );
      expect(find.byType(CarteTrajet), findsNothing);
      // rien de modifié : rien à enregistrer
      expect(
        tester
            .widget<FilledButton>(
              find.ancestor(
                of: enregistrer,
                matching: find.byType(FilledButton),
              ),
            )
            .enabled,
        isFalse,
      );
    });

    testWidgets("moins de places que réservées : l'erreur s'affiche sous le "
        'champ (A3)', (tester) async {
      await ouvrir(tester);
      await choisirPlaces(tester, '3 places', '1 place');
      expect(find.text('Modifié (auparavant 3 places)'), findsOneWidget);

      await toucher(tester, enregistrer);

      expect(
        find.text(
          '2 places sont déjà réservées : vous ne pouvez pas en proposer '
          'moins.',
        ),
        findsOneWidget,
      );
      expect(find.text(ModifierTrajetViewModel.messageChamps), findsOneWidget);
      expect(modifications, isEmpty);
    });

    testWidgets("nouvelle heure : retour au détail mis à jour, avec une "
        'confirmation (maquette 37)', (tester) async {
      reponseModification = () =>
          json({'data': trajetJson(date: depart.copyWith(hour: 9, minute: 0))});
      await ouvrir(tester);

      await toucher(tester, find.text('08:15'));
      // horloge en français
      expect(find.text('Annuler'), findsWidgets);
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).hitTestable().first, '9');
      await tester.enterText(find.byType(TextField).hitTestable().last, '00');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Modifié (auparavant 08:15)'), findsOneWidget);

      await toucher(tester, enregistrer);

      expect(find.text('Mon trajet'), findsOneWidget);
      expect(find.text('Trajet mis à jour.'), findsOneWidget);
      expect(find.text('09:00 • Bidart'), findsOneWidget);
      expect(modifications.single.keys, ['date_heure_depart']);
    });

    testWidgets("nouveau départ : aperçu du nouvel itinéraire", (tester) async {
      await ouvrir(tester);

      final champ = find.descendant(
        of: find.byKey(const Key('champ-depart')),
        matching: find.byType(TextField),
      );
      await tester.enterText(champ, 'basques');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      await toucher(tester, find.text('Place des Basques'));

      expect(find.byType(CarteTrajet), findsOneWidget);
      expect(find.text('15,2 km • 30 min • arrivée à 08:45'), findsOneWidget);
      expect(apercus, hasLength(1));
    });

    testWidgets(
      'trajet déjà parti : le message du serveur reste visible (A4)',
      (tester) async {
        const message =
            'Ce trajet est déjà parti, il ne peut plus être modifié.';
        reponseModification = () => json({'message': message}, 409);
        await ouvrir(tester);
        await choisirPlaces(tester, '3 places', '4 places');
        await toucher(tester, enregistrer);

        expect(find.text(message), findsOneWidget);
        expect(find.text('Modifier le trajet'), findsOneWidget);
      },
    );

    testWidgets('retirer un point demande confirmation si des places sont '
        'réservées', (tester) async {
      await ouvrir(tester);

      await toucher(tester, find.byIcon(Icons.delete_outline));
      await toucher(tester, find.text('Garder'));
      expect(find.byType(ChampAdresse), findsNWidgets(3));

      await toucher(tester, find.byIcon(Icons.delete_outline));
      await toucher(tester, find.text('Retirer'));
      expect(find.byType(ChampAdresse), findsNWidgets(2));

      await toucher(tester, enregistrer);
      expect(modifications.single, {'points_rendez_vous': <Object>[]});
    });

    testWidgets('Annuler : confirmation seulement si le trajet a changé (A1)', (
      tester,
    ) async {
      await ouvrir(tester);
      await toucher(tester, find.text('Annuler'));
      expect(find.text('Mon trajet'), findsOneWidget);

      await toucher(tester, find.text('Modifier le trajet'));
      await choisirPlaces(tester, '3 places', '4 places');
      await toucher(tester, find.text('Annuler'));
      await toucher(tester, find.text('Abandonner'));

      expect(find.text('Mon trajet'), findsOneWidget);
      expect(find.text('Trajet mis à jour.'), findsNothing);
      expect(modifications, isEmpty);
    });
  });
}
