import 'dart:convert';

import 'package:covoit_campus/main.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/auth_service.dart';
import 'package:covoit_campus/services/onboarding_storage.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/view_models/auth_view_model.dart';
import 'package:covoit_campus/view_models/onboarding_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AuthViewModel auth;

  /// Prénom du compte connecté, modifiable pendant un test.
  late String prenom;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({OnboardingStorage.cle: true});
    prenom = 'Sarah';
  });

  Future<void> lancerApp(WidgetTester tester) async {
    // Taille d'un petit téléphone (360 x 800).
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final backend = MockClient((request) async {
      final utilisateur = {
        'id_utilisateur': 1,
        'nom': 'Legrand',
        'prenom': prenom,
        'email_universitaire': 'test@univ-pau.fr',
        'type_membre': 'personnel',
      };
      return switch (request.url.path) {
        '/api/v1/user' => http.Response(jsonEncode(utilisateur), 200),
        '/api/v1/me' => http.Response(jsonEncode({'data': utilisateur}), 200),
        '/api/v1/dev/login' => http.Response(
          jsonEncode({
            'token': 'abc',
            'utilisateur': {...utilisateur, 'id': 1, 'email': 'a@univ-pau.fr'},
          }),
          200,
        ),
        _ => http.Response('', 404),
      };
    });

    final tokenStorage = TokenStorage();
    await tokenStorage.save('abc');
    final client = ApiClient(tokenStorage: tokenStorage, httpClient: backend);
    auth = AuthViewModel(AuthService(client, tokenStorage), client);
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
  }

  final barre = find.byType(BottomNavigationBar);

  Future<void> ouvrir(WidgetTester tester, String onglet) async {
    await tester.tap(find.descendant(of: barre, matching: find.text(onglet)));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
  }

  int ongletActif(WidgetTester tester) =>
      tester.widget<BottomNavigationBar>(barre).currentIndex;

  testWidgets('les cinq onglets ouvrent leur écran', (tester) async {
    await lancerApp(tester);
    expect(ongletActif(tester), 0);

    await ouvrir(tester, 'Publier');
    expect(find.text('Publier un trajet'), findsOneWidget);
    await ouvrir(tester, 'Trajets');
    expect(find.text('Mes trajets'), findsOneWidget);
    await ouvrir(tester, 'Messages');
    expect(ongletActif(tester), 3);
    await ouvrir(tester, 'Profil');
    expect(find.text('Sarah L.'), findsOneWidget);
    await ouvrir(tester, 'Accueil');
    expect(find.textContaining('Bonjour'), findsOneWidget);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets("une page ouverte depuis un onglet cache la barre", (
    tester,
  ) async {
    await lancerApp(tester);
    await ouvrir(tester, 'Profil');

    await tester.tap(find.text('Devenir conducteur'));
    await tester.pumpAndSettle();
    expect(barre, findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(ongletActif(tester), 4);
  });

  testWidgets("bouton retour d'Android : revient à l'accueil", (tester) async {
    await lancerApp(tester);
    await ouvrir(tester, 'Messages');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(ongletActif(tester), 0);
  });

  testWidgets("changer de compte n'affiche pas le profil du précédent", (
    tester,
  ) async {
    await lancerApp(tester);
    await ouvrir(tester, 'Profil');
    expect(find.text('Sarah L.'), findsOneWidget);

    await auth.logout();
    await tester.pumpAndSettle();
    expect(barre, findsNothing);
    // Accueil non identifié, puis écran de connexion.
    await tester.tap(find.text('Passer'));
    await tester.pumpAndSettle();

    prenom = 'Paul';
    await auth.loginDev();
    await tester.pumpAndSettle();
    expect(ongletActif(tester), 0);
    await ouvrir(tester, 'Profil');
    expect(find.text('Paul L.'), findsOneWidget);
    expect(find.text('Sarah L.'), findsNothing);
  });
}
