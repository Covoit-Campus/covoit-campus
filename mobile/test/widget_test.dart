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
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/faux_backend.dart';

void main() {
  late TokenStorage tokenStorage;
  late ApiClient apiClient;
  late AuthViewModel auth;
  late OnboardingViewModel onboarding;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    // Présentation déjà vue : ces tests portent sur la connexion.
    SharedPreferences.setMockInitialValues({OnboardingStorage.cle: true});
    onboarding = OnboardingViewModel(OnboardingStorage());
    tokenStorage = TokenStorage();
    apiClient = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: fauxBackend(),
    );
    auth = AuthViewModel(AuthService(apiClient, tokenStorage), apiClient);
  });

  Future<void> lancerApp(WidgetTester tester) async {
    await auth.init();
    await onboarding.init();
    await tester.pumpWidget(
      CovoitCampusApp(
        apiClient: apiClient,
        authViewModel: auth,
        onboardingViewModel: onboarding,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('non connecté : redirigé vers la connexion', (tester) async {
    await lancerApp(tester);

    expect(find.text('Se connecter (mode dev)'), findsOneWidget);
    expect(find.text('API : ok'), findsOneWidget);
    expect(find.text('Bonjour Utilisateur'), findsNothing);
  });

  testWidgets("connexion puis accès à l'accueil privé", (tester) async {
    await lancerApp(tester);

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('Bonjour Utilisateur'), findsOneWidget);
  });

  testWidgets('jeton déjà enregistré : session reprise', (tester) async {
    await tokenStorage.save('abc');
    await lancerApp(tester);

    expect(find.text('Bonjour Utilisateur'), findsOneWidget);
  });
}
