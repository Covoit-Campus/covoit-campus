import 'dart:async';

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
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/faux_backend.dart';
import 'helpers/faux_navigateur.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({OnboardingStorage.cle: true});
  });

  Future<void> lancerApp(
    WidgetTester tester,
    FauxNavigateur navigateur, {
    http.Response Function()? echange,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final tokenStorage = TokenStorage();
    final client = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: fauxBackend(echange: echange),
    );
    final auth = AuthViewModel(
      AuthService(client, tokenStorage, navigateur: navigateur),
      client,
    );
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

  Future<void> toucher(WidgetTester tester, String texte) async {
    await tester.tap(find.text(texte));
    await tester.pumpAndSettle();
  }

  /// « Se connecter » est aussi le titre de l'écran.
  final ligneConnexion = find.text('Avec mon adresse e-mail universitaire');

  Future<void> verifierAccessibilite(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  testWidgets("connexion en cours, puis accueil ; session gardée", (
    tester,
  ) async {
    final reponse = Completer<Uri?>();
    await lancerApp(tester, FauxNavigateur.avec(() => reponse.future));
    await verifierAccessibilite(tester);

    await tester.tap(ligneConnexion);
    await tester.pump();
    expect(find.text('Connexion en cours…'), findsOneWidget);

    reponse.complete(Uri.parse('covoitcampus://auth?code=ok'));
    await tester.pumpAndSettle();
    expect(find.text('Bonjour, Utilisateur 👋'), findsOneWidget);

    // Relance de l'application avec le même stockage.
    await tester.pumpWidget(const SizedBox());
    await lancerApp(tester, FauxNavigateur());
    expect(find.text('Bonjour, Utilisateur 👋'), findsOneWidget);
  });

  testWidgets("création de compte : l'attente parle d'inscription", (
    tester,
  ) async {
    var reponse = Completer<Uri?>();
    await lancerApp(tester, FauxNavigateur.avec(() => reponse.future));

    await tester.tap(find.text('Créer un compte'));
    await tester.pump();
    expect(find.text('Inscription'), findsOneWidget);
    expect(find.text('Inscription en cours…'), findsOneWidget);
    expect(find.text('Connexion en cours…'), findsNothing);

    // Une connexion lancée ensuite retrouve ses textes.
    reponse.complete(null);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    reponse = Completer<Uri?>();
    await tester.tap(ligneConnexion);
    await tester.pump();
    expect(find.text('Connexion en cours…'), findsOneWidget);
    reponse.complete(null);
    await tester.pumpAndSettle();
  });

  testWidgets("compte banni : accès refusé, puis retour à l'accueil", (
    tester,
  ) async {
    await lancerApp(
      tester,
      FauxNavigateur('covoitcampus://auth?erreur=compte_banni'),
    );
    await tester.tap(ligneConnexion);
    await tester.pumpAndSettle();

    expect(find.text('Accès refusé'), findsOneWidget);
    expect(find.textContaining('a été banni'), findsOneWidget);
    await verifierAccessibilite(tester);

    await toucher(tester, "Retour à l'accueil");
    expect(find.text('Continuer'), findsOneWidget);
  });

  testWidgets("403 à l'échange du code : accès refusé, pas de session", (
    tester,
  ) async {
    await lancerApp(
      tester,
      FauxNavigateur('covoitcampus://auth?code=ok'),
      echange: () => http.Response(
        '{"message":"Votre compte est suspendu ou banni."}',
        403,
      ),
    );
    await tester.tap(ligneConnexion);
    await tester.pumpAndSettle();

    expect(find.text('Accès refusé'), findsOneWidget);
    expect(find.text('Votre compte est suspendu ou banni.'), findsOneWidget);
    expect(await TokenStorage().read(), isNull);
  });

  testWidgets('trop de tentatives (429) : retour au choix avec un message', (
    tester,
  ) async {
    await lancerApp(
      tester,
      FauxNavigateur('covoitcampus://auth?code=ok'),
      echange: () => http.Response(
        '{"message":"Trop de requêtes"}',
        429,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    await tester.tap(ligneConnexion);
    await tester.pumpAndSettle();

    expect(find.textContaining('Trop de tentatives'), findsOneWidget);
    expect(ligneConnexion, findsOneWidget);
    expect(find.text('Accès refusé'), findsNothing);
  });

  testWidgets('Keycloak indisponible : réessayer relance la connexion', (
    tester,
  ) async {
    final navigateur = FauxNavigateur(
      'covoitcampus://auth?erreur=keycloak_indisponible',
    );
    await lancerApp(tester, navigateur);
    await tester.tap(ligneConnexion);
    await tester.pumpAndSettle();

    expect(find.text('Service de connexion indisponible'), findsOneWidget);
    expect(find.text("Retour à l'accueil"), findsOneWidget);
    await verifierAccessibilite(tester);

    await toucher(tester, 'Réessayer');
    expect(navigateur.ouvertures, hasLength(2));
  });

  testWidgets("bouton retour d'Android sur une erreur : retour au choix", (
    tester,
  ) async {
    await lancerApp(
      tester,
      FauxNavigateur('covoitcampus://auth?erreur=compte_suspendu'),
    );
    await toucher(tester, 'Créer un compte');
    expect(find.text('Accès refusé'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(ligneConnexion, findsOneWidget);
  });

  testWidgets('annulation : retour au choix sans erreur', (tester) async {
    await lancerApp(
      tester,
      FauxNavigateur('covoitcampus://auth?erreur=connexion_annulee'),
    );
    await toucher(tester, 'Créer un compte');

    expect(ligneConnexion, findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsNothing);
  });

  testWidgets("« Créer un compte » ouvre l'inscription, « Réessayer » aussi", (
    tester,
  ) async {
    final navigateur = FauxNavigateur(
      'covoitcampus://auth?erreur=keycloak_indisponible',
    );
    await lancerApp(tester, navigateur);

    await toucher(tester, 'Créer un compte');
    await toucher(tester, 'Réessayer');

    expect(navigateur.ouvertures, hasLength(2));
    for (final url in navigateur.ouvertures) {
      expect(url.queryParameters, {'inscription': '1'});
    }
  });

  testWidgets('connexion expirée : retour au choix avec un message', (
    tester,
  ) async {
    await lancerApp(
      tester,
      FauxNavigateur('covoitcampus://auth?erreur=session_expiree'),
    );
    await tester.tap(ligneConnexion);
    await tester.pumpAndSettle();

    expect(find.text('La connexion a expiré, recommencez.'), findsOneWidget);
    await verifierAccessibilite(tester);
  });
}
