import 'dart:convert';

import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/auth_service.dart';
import 'package:covoit_campus/services/push_service.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/view_models/auth_view_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Retient les abonnements push demandés (TS40).
class FauxPush extends PushService {
  final appels = <String>[];

  @override
  Future<void> demarrer() async {}

  @override
  Future<void> abonner(String? topic) async => appels.add('abonner $topic');

  @override
  Future<void> desabonner() async => appels.add('desabonner');
}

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
    expect(vm.messageDeconnexion, AuthViewModel.messageSessionExpiree);
  });

  /// Backend où la session de « Utilisateur TEST » est ouverte et où la
  /// déconnexion répond [logout].
  MockClient backendConnecte(Future<http.Response> Function() logout) =>
      MockClient((request) async {
        if (request.url.path == '/api/v1/auth/logout') return logout();
        return http.Response(
          '{"id_utilisateur":1,"nom":"TEST","prenom":"Utilisateur",'
          '"email":"test@etud.univ-pau.fr"}',
          200,
        );
      });

  final reponsesLogout = {
    'acceptée': () async => http.Response('{}', 200),
    'refusée (jeton déjà expiré)': () async => http.Response('{}', 401),
    'en erreur': () async => http.Response('{}', 500),
    'sans réseau': () async => throw http.ClientException('hors ligne'),
  };
  for (final MapEntry(key: cas, value: reponse) in reponsesLogout.entries) {
    test('déconnexion $cas : jeton effacé et au revoir', () async {
      await tokenStorage.save('abc');
      final vm = creerViewModel(backendConnecte(reponse));
      await vm.init();
      expect(vm.status, AuthStatus.connecte);

      await vm.logout();

      expect(vm.status, AuthStatus.deconnecte);
      expect(vm.utilisateur, isNull);
      expect(vm.messageDeconnexion, AuthViewModel.messageAuRevoir);
      expect(await tokenStorage.read(), isNull);
    });
  }

  test('un 401 sans session ouverte ne dit pas « session expirée »', () async {
    final client = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: MockClient((_) async => http.Response('{}', 401)),
    );
    final vm = AuthViewModel(AuthService(client, tokenStorage), client);
    await vm.init();

    await expectLater(
      client.post('/v1/auth/token'),
      throwsA(isA<UnauthorizedException>()),
    );

    expect(vm.messageDeconnexion, isNull);
  });

  test('push : abonné au topic à la connexion, désabonné au départ', () async {
    final push = FauxPush();
    final client = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/v1/auth/logout') {
          return http.Response('{"message":"ok"}', 200);
        }
        return http.Response(
          jsonEncode({
            'token': 'abc',
            'utilisateur': {
              'id': 1,
              'nom': 'TEST',
              'prenom': 'Utilisateur',
              'email': 'test@etud.univ-pau.fr',
              'topic_push': 'dev-utilisateur-test',
            },
          }),
          200,
        );
      }),
    );
    final vm = AuthViewModel(
      AuthService(client, tokenStorage),
      client,
      push: push,
    );

    await vm.loginDev();
    expect(vm.utilisateur?.topicPush, 'dev-utilisateur-test');
    expect(push.appels, ['abonner dev-utilisateur-test']);

    await vm.logout();
    expect(push.appels.last, 'desabonner');
  });
}
