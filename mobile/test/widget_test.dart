import 'dart:convert';

import 'package:covoit_campus/main.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/auth_service.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/view_models/auth_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Faux backend qui répond aux 3 routes utilisées par l'application.
MockClient fauxBackend() {
  const utilisateur = {
    'nom': 'TEST',
    'prenom': 'Utilisateur',
    'email': 'test@etud.univ-pau.fr',
  };
  return MockClient((request) async {
    switch (request.url.path) {
      case '/api/v1/health':
        return http.Response('{"status":"ok"}', 200);
      case '/api/v1/dev/login':
        return http.Response(
          jsonEncode({
            'token': 'abc',
            'utilisateur': {'id': 1, ...utilisateur},
          }),
          200,
        );
      case '/api/v1/user':
        return http.Response(
          jsonEncode({'id_utilisateur': 1, ...utilisateur}),
          200,
        );
      default:
        return http.Response('', 404);
    }
  });
}

void main() {
  late TokenStorage tokenStorage;
  late ApiClient apiClient;
  late AuthViewModel auth;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    tokenStorage = TokenStorage();
    apiClient = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: fauxBackend(),
    );
    auth = AuthViewModel(AuthService(apiClient, tokenStorage), apiClient);
  });

  Future<void> lancerApp(WidgetTester tester) async {
    await auth.init();
    await tester.pumpWidget(
      CovoitCampusApp(apiClient: apiClient, authViewModel: auth),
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
