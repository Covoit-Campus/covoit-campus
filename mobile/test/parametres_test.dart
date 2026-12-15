import 'package:covoit_campus/main.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/auth_service.dart';
import 'package:covoit_campus/services/onboarding_storage.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/theme/app_colors.dart';
import 'package:covoit_campus/view_models/auth_view_model.dart';
import 'package:covoit_campus/view_models/onboarding_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/faux_backend.dart';

/// Écran Paramètres et déconnexion (TS11).
void main() {
  late List<http.Request> requetes;
  late bool sessionExpiree;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({OnboardingStorage.cle: true});
    requetes = [];
    sessionExpiree = false;
  });

  Future<void> toucher(WidgetTester tester, Finder cible) async {
    await tester.tap(cible);
    await tester.pumpAndSettle();
  }

  /// Ouvre l'application connectée, sur l'écran Paramètres.
  Future<void> ouvrirParametres(
    WidgetTester tester, {
    List<Map<String, Object?>> voitures = const [],
  }) async {
    // Taille d'un petit téléphone (360 x 800).
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final tokenStorage = TokenStorage();
    await tokenStorage.save('abc');
    final client = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: fauxBackend(
        voitures: voitures,
        requetes: requetes,
        sessionExpiree: () => sessionExpiree,
      ),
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
    await toucher(tester, find.text('Paramètres'));
  }

  Future<void> verifierAccessibilite(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  final boutonDeconnexion = find.widgetWithText(FilledButton, 'Se déconnecter');
  final barre = find.byType(BottomNavigationBar);

  bool deconnexionEnvoyee() =>
      requetes.any((r) => r.url.path == '/api/v1/auth/logout');

  testWidgets("entrées de la V1, avec la barre d'onglets", (tester) async {
    await ouvrirParametres(tester);

    expect(barre, findsOneWidget);
    expect(find.text('Mon profil'), findsOneWidget);
    expect(find.text('Devenir conducteur'), findsOneWidget);
    expect(find.text("Découvrir Covoit'Campus"), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(3));
    expect(
      tester
          .widget<FilledButton>(boutonDeconnexion)
          .style
          ?.backgroundColor
          ?.resolve({}),
      AppColors.error,
    );
    await verifierAccessibilite(tester);

    await toucher(tester, find.text("Découvrir Covoit'Campus"));
    expect(find.text('Passer'), findsOneWidget);
    // Connecté : aucun bandeau de déconnexion.
    expect(find.text(AuthViewModel.messageAuRevoir), findsNothing);
  });

  testWidgets('avec un véhicule : son nom', (tester) async {
    await ouvrirParametres(
      tester,
      voitures: [
        {
          'plaque_immatriculation': 'AB-123-CD',
          'marque': 'Renault',
          'modele': 'Clio',
        },
      ],
    );

    expect(find.text('Mon véhicule'), findsOneWidget);
    expect(find.text('Renault Clio'), findsOneWidget);
    expect(find.text('Devenir conducteur'), findsNothing);
  });

  testWidgets("retour au profil : bouton d'Android et onglet", (tester) async {
    await ouvrirParametres(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Mes avis'), findsOneWidget);

    await toucher(tester, find.text('Paramètres'));
    await toucher(tester, find.text('Profil'));
    expect(find.text('Mes avis'), findsOneWidget);
  });

  testWidgets('annuler la déconnexion : rien ne change', (tester) async {
    await ouvrirParametres(tester);
    await toucher(tester, boutonDeconnexion);

    expect(find.text('Se déconnecter ?'), findsOneWidget);
    await verifierAccessibilite(tester);

    await toucher(tester, find.text('Annuler'));
    expect(find.text('Se déconnecter ?'), findsNothing);
    expect(find.text('Paramètres'), findsOneWidget);
    expect(deconnexionEnvoyee(), isFalse);
    expect(await TokenStorage().read(), 'abc');
  });

  testWidgets(
    "confirmer : session fermée, jeton effacé et message d'au revoir",
    (tester) async {
      await ouvrirParametres(tester);
      await toucher(tester, boutonDeconnexion);
      await toucher(tester, boutonDeconnexion.last);

      final envoi = requetes.singleWhere(
        (r) => r.url.path == '/api/v1/auth/logout',
      );
      expect(envoi.method, 'POST');
      expect(envoi.headers['Authorization'], 'Bearer abc');
      expect(envoi.url.toString(), isNot(contains('abc')));
      expect(await TokenStorage().read(), isNull);

      expect(barre, findsNothing);
      expect(find.text(AuthViewModel.messageAuRevoir), findsOneWidget);
      await verifierAccessibilite(tester);

      await toucher(tester, find.text('Passer'));
      expect(find.text('Créer un compte'), findsOneWidget);
      expect(find.text(AuthViewModel.messageAuRevoir), findsNothing);
    },
  );

  testWidgets("session expirée (401) : retour à l'accueil avec un message", (
    tester,
  ) async {
    await ouvrirParametres(tester);

    sessionExpiree = true;
    // Le véhicule recharge /me à chaque ouverture des Paramètres.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await toucher(tester, find.text('Paramètres'));

    expect(find.text(AuthViewModel.messageSessionExpiree), findsOneWidget);
    expect(barre, findsNothing);
    expect(await TokenStorage().read(), isNull);
  });
}
