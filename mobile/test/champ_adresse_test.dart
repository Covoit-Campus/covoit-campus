import 'dart:async';
import 'dart:convert';

import 'package:covoit_campus/models/adresse.dart';
import 'package:covoit_campus/services/adresse_service.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/champ_adresse_view_model.dart';
import 'package:covoit_campus/widgets/champ_adresse.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

/// Suggestions d'adresses (TS21).
void main() {
  /// Recherches reçues par le faux serveur, dans l'ordre.
  late List<String> recherches;

  /// Réponse du faux serveur à une recherche.
  late Future<http.Response> Function(String recherche) repondre;
  late ApiClient client;

  http.Response json(Object corps, [int statut = 200]) => http.Response(
    jsonEncode(corps),
    statut,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  Map<String, Object> ligne(String rue, String ville) => {
    'libelle': '$rue 64100 $ville',
    'ville': ville,
    'code_postal': '64100',
    'latitude': 43.49,
    'longitude': -1.47,
  };

  final campus = json({
    'data': [
      {
        'id_campus': 2,
        'nom_campus': 'Montaury',
        'adresse_campus': '2 allée du Parc Montaury, 64600 Anglet',
        'latitude': 43.479521,
        'longitude': -1.509437,
        'universite': 'UPPA',
      },
      {
        'id_campus': 1,
        'nom_campus': 'Nive',
        'adresse_campus': '8 allée des Platanes, 64100 Bayonne',
        'latitude': 43.488303,
        'longitude': -1.472447,
        'universite': 'UPPA',
      },
    ],
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    recherches = [];
    repondre = (_) async => json({
      'data': [ligne('Place des Basques', 'Bayonne')],
    });
    client = ApiClient(
      tokenStorage: TokenStorage(),
      baseUrl: 'http://api.test/api',
      httpClient: MockClient((requete) async {
        if (requete.url.path == '/api/v1/campus') return campus;
        if (requete.url.path != '/api/v1/adresses') return json({}, 404);
        final recherche = requete.url.queryParameters['q']!;
        recherches.add(recherche);
        return repondre(recherche);
      }),
    );
  });

  test('campus : ville et code postal lus dans son adresse', () async {
    final montaury = (await AdresseService(client).fetchCampus()).first;

    expect(montaury.libelle, 'Campus Montaury');
    expect(montaury.ville, 'Anglet');
    expect(montaury.codePostal, '64600');
    expect(montaury.idCampus, 2);
    expect(montaury.precision, '2 allée du Parc Montaury, 64600 Anglet');
  });

  group('ViewModel', () {
    late ChampAdresseViewModel vm;

    setUp(() => vm = ChampAdresseViewModel(AdresseService(client)));
    tearDown(() => vm.dispose());

    // testWidgets : son horloge simulée permet de mesurer les 300 ms.
    testWidgets('moins de 3 caractères : aucun appel', (tester) async {
      for (final texte in ['b', 'ba', 'ba ', '  ba  ']) {
        vm.saisir(texte);
        await tester.pump(const Duration(seconds: 1));
      }

      expect(recherches, isEmpty);
      expect(vm.etat, ChampAdresseEtat.repos);
    });

    testWidgets('un seul appel, 300 ms après la dernière frappe', (
      tester,
    ) async {
      for (final texte in ['bay', 'bayo', 'bayon', 'bayonne']) {
        vm.saisir(texte);
        await tester.pump(const Duration(milliseconds: 299));
      }
      expect(recherches, isEmpty);

      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(recherches, ['bayonne']);
      expect(vm.etat, ChampAdresseEtat.resultats);
      expect(vm.adresses.single.ville, 'Bayonne');

      // Un espace de plus ne relance pas la recherche.
      vm.saisir('bayonne ');
      await tester.pump(const Duration(seconds: 1));
      expect(recherches, hasLength(1));
    });

    testWidgets("une réponse en retard n'écrase pas la dernière", (
      tester,
    ) async {
      final lente = Completer<http.Response>();
      repondre = (recherche) async => recherche == 'bay'
          ? lente.future
          : json({
              'data': [ligne('Rue Gambetta', 'Biarritz')],
            });

      vm.saisir('bay');
      await tester.pump(ChampAdresseViewModel.attente);
      expect(vm.etat, ChampAdresseEtat.chargement);
      vm.saisir('gambetta');
      await tester.pump(ChampAdresseViewModel.attente);
      await tester.pump();

      lente.complete(
        json({
          'data': [ligne('Place des Basques', 'Bayonne')],
        }),
      );
      await tester.pump();
      expect(vm.adresses.single.titre, 'Rue Gambetta');
    });

    testWidgets('adresse choisie, puis texte modifié', (tester) async {
      vm.saisir('basques');
      await tester.pump(ChampAdresseViewModel.attente);
      await tester.pump();

      vm.choisir(vm.adresses.single);
      expect(vm.texte, 'Place des Basques 64100 Bayonne');
      expect(vm.choisie!.latitude, 43.49);
      expect(vm.adresses, isEmpty);

      vm.saisir('Place des Basques 64100 Bayonn');
      expect(vm.choisie, isNull);
      await tester.pump(ChampAdresseViewModel.attente);
      await tester.pump();
    });

    testWidgets('aucun résultat, puis erreur et nouvel essai', (tester) async {
      repondre = (_) async => json({'data': <Object>[]});
      vm.saisir('qsdfghjkl');
      await tester.pump(ChampAdresseViewModel.attente);
      await tester.pump();
      expect(vm.etat, ChampAdresseEtat.introuvable);

      repondre = (_) async => json({'message': 'Indisponible.'}, 503);
      vm.saisir('bayonne');
      await tester.pump(ChampAdresseViewModel.attente);
      await tester.pump();
      expect(vm.etat, ChampAdresseEtat.erreur);
      expect(vm.messageErreur, 'Indisponible.');

      repondre = (_) async => json({
        'data': [ligne('Place des Basques', 'Bayonne')],
      });
      await vm.reessayer();
      expect(vm.etat, ChampAdresseEtat.resultats);
    });
  });

  group('Champ', () {
    late List<Adresse?> recues;

    Future<void> afficher(WidgetTester tester, {Adresse? initiale}) async {
      recues = [];
      await tester.pumpWidget(
        Provider<ApiClient>.value(
          value: client,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ChampAdresse(
                  libelle: 'Départ',
                  initiale: initiale,
                  onChanged: recues.add,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> saisir(WidgetTester tester, String texte) async {
      await tester.enterText(find.byType(TextField), texte);
      await tester.pump(ChampAdresseViewModel.attente);
      await tester.pumpAndSettle();
    }

    String texteDuChamp(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField)).controller!.text;

    Future<void> verifierAccessibilite(WidgetTester tester) async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }

    testWidgets('saisie, suggestions puis sélection', (tester) async {
      await afficher(tester);
      await saisir(tester, 'place des b');

      expect(find.text('Résultats'), findsOneWidget);
      expect(find.text('Place des Basques'), findsOneWidget);
      expect(find.text('64100 Bayonne'), findsOneWidget);
      await verifierAccessibilite(tester);

      await tester.tap(find.text('Place des Basques'));
      await tester.pumpAndSettle();

      expect(recues.single!.libelle, 'Place des Basques 64100 Bayonne');
      expect(recues.single!.latitude, 43.49);
      expect(recues.single!.longitude, -1.47);
      expect(texteDuChamp(tester), 'Place des Basques 64100 Bayonne');
      expect(find.text('Résultats'), findsNothing);

      // Modifier le texte annule le choix : le formulaire reçoit null.
      await saisir(tester, 'place');
      expect(recues, hasLength(2));
      expect(recues.last, isNull);
    });

    testWidgets("campus : proposés avant la saisie, sans appel à l'API", (
      tester,
    ) async {
      await afficher(tester);
      expect(find.text('Campus suggérés'), findsNothing);

      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(find.text('Campus suggérés'), findsOneWidget);
      expect(find.text('Campus Nive'), findsOneWidget);

      await saisir(tester, 'mo');
      expect(find.text('Campus Nive'), findsNothing);
      await tester.tap(find.text('Campus Montaury'));
      await tester.pumpAndSettle();

      expect(recues.single!.idCampus, 2);
      expect(recues.single!.ville, 'Anglet');
      expect(recherches, isEmpty);
    });

    testWidgets('adresse introuvable, puis effacée', (tester) async {
      repondre = (_) async => json({'data': <Object>[]});
      await afficher(tester);
      await saisir(tester, 'qsdfghjkl');
      expect(find.text(ChampAdresse.messageIntrouvable), findsOneWidget);
      await verifierAccessibilite(tester);

      await tester.tap(find.byTooltip("Effacer l'adresse"));
      await tester.pumpAndSettle();
      expect(texteDuChamp(tester), isEmpty);
      expect(find.text('Campus suggérés'), findsOneWidget);
    });

    testWidgets('service indisponible : message et « Réessayer »', (
      tester,
    ) async {
      repondre = (_) async => json({'message': 'Indisponible.'}, 503);
      await afficher(tester);
      await saisir(tester, 'basques');
      expect(find.text('Indisponible.'), findsOneWidget);

      repondre = (_) async => json({
        'data': [ligne('Place des Basques', 'Bayonne')],
      });
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Place des Basques'), findsOneWidget);
    });

    testWidgets('recherche en cours : indicateur de chargement', (
      tester,
    ) async {
      final reponse = Completer<http.Response>();
      repondre = (_) => reponse.future;
      await afficher(tester);
      await tester.enterText(find.byType(TextField), 'basques');
      await tester.pump(ChampAdresseViewModel.attente);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      reponse.complete(json({'data': <Object>[]}));
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('adresse déjà connue : affichée sans recherche (TS28)', (
      tester,
    ) async {
      await afficher(
        tester,
        initiale: const Adresse(
          libelle: 'Mairie 64210 Bidart',
          ville: 'Bidart',
          latitude: 43.43,
          longitude: -1.59,
        ),
      );

      expect(texteDuChamp(tester), 'Mairie 64210 Bidart');
      expect(recues, isEmpty);
      expect(recherches, isEmpty);
    });
  });
}
