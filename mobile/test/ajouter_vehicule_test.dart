import 'dart:async';
import 'dart:convert';

import 'package:covoit_campus/main.dart';
import 'package:covoit_campus/models/vehicule.dart';
import 'package:covoit_campus/screens/ajouter_vehicule_screen.dart';
import 'package:covoit_campus/screens/vehicule_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/auth_service.dart';
import 'package:covoit_campus/services/onboarding_storage.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/services/vehicule_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/ajouter_vehicule_view_model.dart';
import 'package:covoit_campus/view_models/auth_view_model.dart';
import 'package:covoit_campus/view_models/onboarding_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/faux_backend.dart';

/// Devenir conducteur et ajout du véhicule (TS17).
void main() {
  late List<http.Request> requetes;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({OnboardingStorage.cle: true});
    requetes = [];
  });

  /// Taille d'un petit téléphone (360 x 800).
  void petitTelephone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  VehiculeService creerService(MockClientHandler reponse) => VehiculeService(
    ApiClient(
      tokenStorage: TokenStorage(),
      baseUrl: 'http://api.test/api',
      httpClient: MockClient((requete) {
        requetes.add(requete);
        return reponse(requete);
      }),
    ),
  );

  http.Response json(Object corps, int statut) => http.Response(
    jsonEncode(corps),
    statut,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  http.Response creee() => json({
    'data': {
      'plaque_immatriculation': 'AB-123-CD',
      'marque': 'Peugeot',
      'modele': '208',
    },
  }, 201);

  Future<void> toucher(WidgetTester tester, Finder cible) async {
    await tester.ensureVisible(cible);
    await tester.pumpAndSettle();
    await tester.tap(cible);
    await tester.pumpAndSettle();
  }

  Future<void> choisir(WidgetTester tester, String champ, String valeur) async {
    await toucher(tester, find.byKey(Key('champ-$champ')));
    await toucher(tester, find.text(valeur).last);
  }

  Future<void> saisir(WidgetTester tester, String champ, String valeur) async {
    await tester.ensureVisible(find.byKey(Key('champ-$champ')));
    await tester.enterText(find.byKey(Key('champ-$champ')), valeur);
    await tester.pumpAndSettle();
  }

  /// Remplit les champs obligatoires.
  Future<void> remplir(WidgetTester tester) async {
    await saisir(tester, 'marque', 'Peugeot');
    await saisir(tester, 'modele', '208');
    await choisir(tester, 'couleur', 'Blanc');
    await saisir(tester, 'plaque', 'ab123cd');
    await choisir(tester, 'places', '4 places');
  }

  final enregistrer = find.text('Enregistrer mon véhicule');

  Future<void> verifierAccessibilite(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  group('formulaire', () {
    late AjouterVehiculeViewModel vm;
    String? resultat;

    /// Ouvre le formulaire par-dessus une page, comme dans l'application.
    Future<void> ouvrir(WidgetTester tester, MockClientHandler reponse) async {
      petitTelephone(tester);
      resultat = null;
      vm = AjouterVehiculeViewModel(creerService(reponse));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                resultat = await Navigator.of(context).push<String>(
                  MaterialPageRoute(
                    builder: (_) => ChangeNotifierProvider.value(
                      value: vm,
                      child: const AjouterVehiculeScreen(),
                    ),
                  ),
                );
              },
              child: const Text('ouvrir'),
            ),
          ),
        ),
      );
      await toucher(tester, find.text('ouvrir'));
    }

    testWidgets('vide : erreurs sous les champs obligatoires, sans appel', (
      tester,
    ) async {
      await ouvrir(tester, (_) async => creee());
      await verifierAccessibilite(tester);
      await toucher(tester, enregistrer);

      for (final message in [
        'La marque est obligatoire.',
        'Le modèle est obligatoire.',
        'La couleur est obligatoire.',
        "La plaque d'immatriculation est obligatoire.",
        'Le nombre de places est obligatoire.',
      ]) {
        expect(find.text(message), findsOneWidget);
      }
      // Année, vignette et photo sont facultatives.
      expect(vm.erreur('annee'), isNull);
      expect(vm.erreur('vignette_critair'), isNull);
      expect(requetes, isEmpty);

      // L'écran est remonté jusqu'à la première erreur.
      expect(
        tester.getTopLeft(find.byKey(const Key('champ-marque'))).dy,
        greaterThan(0),
      );

      // Corriger un champ efface son erreur.
      await saisir(tester, 'modele', '208');
      expect(find.text('Le modèle est obligatoire.'), findsNothing);
    });

    testWidgets('plaque et année mal écrites', (tester) async {
      await ouvrir(tester, (_) async => creee());
      await remplir(tester);
      await saisir(tester, 'plaque', 'ab12');
      await saisir(tester, 'annee', '19');
      await toucher(tester, enregistrer);

      expect(find.text(ReglesVehicule.messagePlaque), findsOneWidget);
      expect(find.text(ReglesVehicule.messageAnnee), findsOneWidget);
      expect(requetes, isEmpty);
    });

    testWidgets('saisie correcte : envoyée puis écran fermé', (tester) async {
      await ouvrir(tester, (_) async => creee());
      await remplir(tester);
      await saisir(tester, 'annee', '2021');
      await choisir(tester, 'vignette', 'Catégorie 0');
      await toucher(tester, enregistrer);

      expect(requetes.single.url.path, '/api/v1/voitures');
      expect(jsonDecode(requetes.single.body), {
        'plaque_immatriculation': 'AB-123-CD',
        'marque': 'Peugeot',
        'modele': '208',
        'couleur': 'Blanc',
        'nb_places': 4,
        'annee': 2021,
        'vignette_critair': 0,
      });
      expect(resultat, 'AB-123-CD');
      expect(find.byType(AjouterVehiculeScreen), findsNothing);
    });

    testWidgets('marque choisie dans la liste', (tester) async {
      await ouvrir(tester, (_) async => creee());
      await remplir(tester);
      await saisir(tester, 'marque', 'ren');
      await toucher(tester, find.text('Renault'));
      await toucher(tester, enregistrer);

      final envoi = jsonDecode(requetes.single.body) as Map<String, dynamic>;
      expect(envoi['marque'], 'Renault');
      // Champs facultatifs vides : non envoyés.
      expect(envoi.containsKey('annee'), isFalse);
      expect(envoi.containsKey('vignette_critair'), isFalse);
    });

    testWidgets('422 : message du serveur sous son champ', (tester) async {
      await ouvrir(
        tester,
        (_) async => json({
          'message': 'Saisie refusée',
          'errors': {
            'couleur': ['Couleur refusée par le serveur.'],
          },
        }, 422),
      );
      await remplir(tester);
      await toucher(tester, enregistrer);

      expect(find.text('Couleur refusée par le serveur.'), findsOneWidget);
      expect(find.text('Blanc'), findsOneWidget);
    });

    testWidgets('409 : plaque déjà enregistrée, la saisie est gardée', (
      tester,
    ) async {
      const message = 'Cette plaque est déjà enregistrée.';
      await ouvrir(tester, (_) async => json({'message': message}, 409));
      await remplir(tester);
      await toucher(tester, enregistrer);

      expect(vm.erreur('plaque_immatriculation'), message);
      expect(find.text(message), findsOneWidget);
      expect(find.text('AB-123-CD'), findsOneWidget);
      expect(resultat, isNull);
    });

    testWidgets("pendant l'envoi : un seul envoi, retour bloqué", (
      tester,
    ) async {
      final reponse = Completer<http.Response>();
      await ouvrir(tester, (_) => reponse.future);
      await remplir(tester);
      await tester.ensureVisible(enregistrer);
      await tester.pumpAndSettle();
      await tester.tap(enregistrer);
      await tester.pump();

      expect(enregistrer, findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(AjouterVehiculeScreen), findsOneWidget);

      reponse.complete(creee());
      await tester.pumpAndSettle();
      expect(resultat, 'AB-123-CD');
      expect(requetes, hasLength(1));
    });

    testWidgets('annuler : direct sans saisie, sinon confirmation', (
      tester,
    ) async {
      await ouvrir(tester, (_) async => creee());
      await toucher(tester, find.text('Annuler'));
      expect(find.byType(AjouterVehiculeScreen), findsNothing);

      await ouvrir(tester, (_) async => creee());
      await saisir(tester, 'modele', '208');
      await toucher(tester, find.text('Annuler'));
      expect(find.text("Abandonner l'ajout ?"), findsOneWidget);
      await toucher(tester, find.text('Continuer'));
      expect(find.text('208'), findsOneWidget);

      await toucher(tester, find.text('Annuler'));
      await toucher(tester, find.text('Abandonner'));
      expect(find.byType(AjouterVehiculeScreen), findsNothing);
      expect(resultat, isNull);
      expect(requetes, isEmpty);
    });
  });

  test('avec une photo : envoi en multipart', () async {
    final service = creerService((_) async => creee());

    final Vehicule vehicule = await service.ajouter(
      plaque: 'AB-123-CD',
      marque: 'Peugeot',
      modele: '208',
      couleur: 'Blanche',
      nbPlaces: 4,
      photoOctets: [1, 2, 3],
      photoNom: 'voiture.jpg',
    );

    expect(vehicule.plaqueImmatriculation, 'AB-123-CD');
    final requete = requetes.single;
    expect(requete.method, 'POST');
    expect(requete.headers['content-type'], startsWith('multipart/form-data'));
    final corps = latin1.decode(requete.bodyBytes);
    expect(corps, contains('name="photo"; filename="voiture.jpg"'));
    expect(corps, contains('name="nb_places"'));
    expect(corps, isNot(contains('vignette_critair')));
  });

  test('photo de plus de 5 Mo refusée, puis retirée', () {
    final vm = AjouterVehiculeViewModel(creerService((_) async => creee()));

    vm.choisirPhoto(List.filled(ReglesVehicule.photoMaxOctets + 1, 0), 'a.jpg');
    expect(vm.erreur('photo'), ReglesVehicule.messagePhoto);
    expect(vm.photoOctets, isNull);

    vm.choisirPhoto([1, 2], 'b.jpg');
    expect(vm.erreur('photo'), isNull);
    expect(vm.aUneSaisie, isTrue);
    vm.retirerPhoto();
    expect(vm.aUneSaisie, isFalse);
  });

  test('mise en forme de la plaque pendant la saisie', () {
    const cas = {
      '': '',
      'a': 'A',
      'ab': 'AB',
      'AB-': 'AB',
      'ab1': 'AB-1',
      'ab123c': 'AB-123-C',
      'ab 123 cd': 'AB-123-CD',
      'AB-123-CDE': 'AB-123-CD',
    };
    for (final MapEntry(key: saisie, value: attendu) in cas.entries) {
      expect(PlaqueFormatter.formater(saisie), attendu);
    }

    // Correction au milieu : le curseur ne saute pas à la fin.
    final corrige = PlaqueFormatter().formatEditUpdate(
      const TextEditingValue(text: 'AB-123-CD'),
      const TextEditingValue(
        text: 'AB-13-CD',
        selection: TextSelection.collapsed(offset: 4),
      ),
    );
    expect(corrige.text, 'AB-13C-D');
    expect(corrige.selection.end, 4);
  });

  testWidgets('parcours complet : du profil au véhicule affiché', (
    tester,
  ) async {
    petitTelephone(tester);
    final tokenStorage = TokenStorage();
    await tokenStorage.save('abc');
    final client = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: fauxBackend(requetes: requetes),
    );
    final auth = AuthViewModel(AuthService(client, tokenStorage), client);
    final onboarding = OnboardingViewModel(OnboardingStorage());
    await auth.init();
    await onboarding.init();
    await tester.pumpWidget(
      CovoitCampusApp(
        apiClient: client,
        authViewModel: auth,
        onboardingViewModel: onboarding,
      ),
    );
    await tester.pumpAndSettle();

    await toucher(tester, find.text('Profil'));
    await toucher(tester, find.text('Devenir conducteur'));
    expect(find.text('Pourquoi sauter le pas ?'), findsOneWidget);
    await verifierAccessibilite(tester);

    await toucher(tester, find.text('Ajouter mon véhicule'));
    await remplir(tester);
    await toucher(tester, enregistrer);

    expect(find.byType(VehiculeScreen), findsOneWidget);
    expect(find.text(VehiculeScreen.messageAjoute), findsOneWidget);
    expect(find.text('Peugeot 208'), findsOneWidget);
    await verifierAccessibilite(tester);

    // Actions collées en bas de l'écran (800 de haut, marge de 16).
    final supprimer = find.widgetWithText(
      OutlinedButton,
      'Supprimer le véhicule',
    );
    expect(tester.getBottomLeft(supprimer).dy, 800 - 16);

    // Retour : le profil montre le véhicule sans relancer l'application.
    await toucher(tester, find.byType(BackButton));
    expect(find.text('Mes véhicules'), findsOneWidget);
    expect(find.textContaining('Peugeot 208'), findsOneWidget);
    expect(find.text('Devenir conducteur'), findsNothing);

    // Rouvrir la fiche ne répète pas la confirmation.
    await toucher(tester, find.text('Mes véhicules'));
    expect(find.text('Peugeot 208'), findsOneWidget);
    expect(find.text(VehiculeScreen.messageAjoute), findsNothing);
  });
}
