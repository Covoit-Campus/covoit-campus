import 'dart:convert';

import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/auth_service.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/view_models/auth_view_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late TokenStorage tokenStorage;

  AuthViewModel creerViewModel(MockClient fakeBackend) {
    final client = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: fakeBackend,
    );
    return AuthViewModel(AuthService(client, tokenStorage), client);
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    tokenStorage = TokenStorage();
  });

  test('sans jeton, init() passe en déconnecté', () async {
    final vm = creerViewModel(MockClient((_) async => http.Response('', 500)));

    await vm.init();

    expect(vm.status, AuthStatus.deconnecte);
  });

  test('loginDev() enregistre le jeton et connecte', () async {
    final vm = creerViewModel(
      MockClient((request) async {
        expect(request.url.path, '/api/v1/dev/login');
        return http.Response(
          jsonEncode({
            'token': 'abc',
            'utilisateur': {
              'id': 1,
              'nom': 'TEST',
              'prenom': 'Utilisateur',
              'email': 'test@etud.univ-pau.fr',
            },
          }),
          200,
        );
      }),
    );

    await vm.loginDev();

    expect(vm.status, AuthStatus.connecte);
    expect(vm.utilisateur?.nomComplet, 'Utilisateur TEST');
    expect(await tokenStorage.read(), 'abc');
  });

  test('un 401 envoie le Bearer, efface le jeton et déconnecte', () async {
    await tokenStorage.save('jeton-expire');
    String? authorizationRecu;
    final vm = creerViewModel(
      MockClient((request) async {
        authorizationRecu = request.headers['Authorization'];
        return http.Response('{"message":"Unauthenticated."}', 401);
      }),
    );

    await vm.init();

    expect(authorizationRecu, 'Bearer jeton-expire');
    expect(vm.status, AuthStatus.deconnecte);
    expect(await tokenStorage.read(), isNull);
  });
}
