import 'package:covoit_campus/main.dart';
import 'package:covoit_campus/router/app_router.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/auth_service.dart';
import 'package:covoit_campus/services/onboarding_storage.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/view_models/auth_view_model.dart';
import 'package:covoit_campus/view_models/onboarding_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/faux_backend.dart';

/// Accueil affiché selon le rôle du compte connecté (TS08).
void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({OnboardingStorage.cle: true});
  });

  /// Lance l'application avec une session déjà ouverte pour ce [role].
  Future<void> lancerApp(WidgetTester tester, String role) async {
    // Taille d'un petit téléphone (360 x 800).
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final tokenStorage = TokenStorage();
    await tokenStorage.save('abc');
    final client = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: fauxBackend(role: role),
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
  }

  Future<void> toucher(WidgetTester tester, Finder cible) async {
    await tester.tap(cible);
    await tester.pumpAndSettle();
  }

  Future<void> aller(WidgetTester tester, String route) async {
    GoRouter.of(tester.element(find.byType(Scaffold).last)).go(route);
    await tester.pumpAndSettle();
  }

  Future<void> verifierAccessibilite(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  /// Touche « Se déconnecter » puis confirme. Renvoie ensuite à la connexion.
  Future<void> seDeconnecter(WidgetTester tester) async {
    await toucher(tester, find.text('Se déconnecter'));
    await toucher(tester, find.text('Se déconnecter').last);
    expect(find.text(AuthViewModel.messageAuRevoir), findsOneWidget);
    await toucher(tester, find.text('Passer'));
    expect(find.text('Créer un compte'), findsOneWidget);
  }

  testWidgets("membre : accueil sans menu du compte", (tester) async {
    await lancerApp(tester, 'membre');

    expect(find.text('Bonjour, Utilisateur 👋'), findsOneWidget);
    expect(find.text("Où vas-tu aujourd'hui ?"), findsOneWidget);
    await verifierAccessibilite(tester);

    // La déconnexion est dans les Paramètres (TS11).
    expect(find.byTooltip('Mon compte'), findsNothing);
  });

  testWidgets("administrateur d'établissement : son université et ses menus", (
    tester,
  ) async {
    await lancerApp(tester, 'admin_etablissement');
    // Le nom de l'université arrive juste après, avec /me.
    await tester.pumpAndSettle();

    expect(find.text("ADMINISTRATEUR D'ÉTABLISSEMENT"), findsOneWidget);
    expect(find.text('UPPA'), findsOneWidget);
    await verifierAccessibilite(tester);

    await toucher(tester, find.text('Module analytique'));
    expect(find.textContaining('arrive bientôt'), findsOneWidget);
    await toucher(tester, find.byType(BackButton));

    await seDeconnecter(tester);
  });

  testWidgets("administrateur de l'application : tableau de bord", (
    tester,
  ) async {
    await lancerApp(tester, 'admin_app');

    expect(find.text("ADMINISTRATEUR DE L'APPLICATION"), findsOneWidget);
    for (final titre in [
      'Utilisateurs',
      'Universités',
      'Signalements',
      'Module analytique',
    ]) {
      expect(find.text(titre), findsOneWidget);
    }
    await verifierAccessibilite(tester);

    await toucher(tester, find.text('Signalements'));
    expect(find.textContaining('arrive bientôt'), findsOneWidget);
  });

  testWidgets("connexion en mode dev : accueil du rôle sans relancer l'appli", (
    tester,
  ) async {
    await lancerApp(tester, 'admin_app');
    await seDeconnecter(tester);

    await toucher(tester, find.text('Se connecter (mode dev)'));
    expect(find.text("ADMINISTRATEUR DE L'APPLICATION"), findsOneWidget);
  });

  testWidgets("un membre ne peut pas ouvrir l'administration", (tester) async {
    await lancerApp(tester, 'membre');

    for (final route in [AppRoutes.adminApp, AppRoutes.adminUniversite]) {
      await aller(tester, route);
      expect(find.text('Bonjour, Utilisateur 👋'), findsOneWidget);
    }
  });

  test('chaque accueil est réservé à son rôle', () {
    const accueils = {
      'membre': AppRoutes.home,
      'admin_etablissement': AppRoutes.adminEtablissement,
      'admin_app': AppRoutes.adminApp,
    };
    for (final MapEntry(key: role, value: accueil) in accueils.entries) {
      expect(AppRoutes.accueilPour(role), accueil);
      for (final autre in accueils.values) {
        expect(AppRoutes.autorisee(autre, role), autre == accueil);
      }
    }
    expect(AppRoutes.accueilPour(null), AppRoutes.home);
    expect(AppRoutes.autorisee(AppRoutes.profil, 'admin_app'), isTrue);
  });
}
