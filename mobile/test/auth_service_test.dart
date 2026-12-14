import 'dart:convert';

import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/auth_service.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'helpers/faux_navigateur.dart';

void main() {
  late TokenStorage tokenStorage;
  late List<http.Request> requetes;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    tokenStorage = TokenStorage();
    requetes = [];
  });

  /// Backend simulé : tout fonctionne, sauf les chemins de [reponses].
  AuthService creerService(
    FauxNavigateur navigateur, {
    Map<String, http.Response Function()> reponses = const {},
  }) {
    final backend = MockClient((request) async {
      requetes.add(request);
      final chemin = request.url.path;
      if (reponses.containsKey(chemin)) return reponses[chemin]!();
      return switch (chemin) {
        '/api/v1/health' => http.Response('{"status":"ok"}', 200),
        '/api/v1/auth/token' => http.Response(
          '{"token":"jeton","type":"Bearer","expire_le":null,'
          '"role":"admin_etablissement"}',
          200,
        ),
        '/api/v1/user' => http.Response(
          jsonEncode({
            'id_utilisateur': 1,
            'nom': 'Legrand',
            'prenom': 'Sarah',
            'email_universitaire': 'sarah.legrand@univ-pau.fr',
            'role_utilisateur': 'admin_etablissement',
          }),
          200,
        ),
        '/auth/keycloak' => http.Response(
          '',
          302,
          headers: {'location': 'http://keycloak.test/connexion'},
        ),
        '/connexion' => http.Response('', 200),
        _ => http.Response('', 404),
      };
    });
    return AuthService(
      ApiClient(
        tokenStorage: tokenStorage,
        httpClient: backend,
        baseUrl: 'http://api.test/api',
      ),
      tokenStorage,
      navigateur: navigateur,
    );
  }

  Matcher echec(EchecConnexion attendu) => throwsA(
    isA<ConnexionException>().having((e) => e.echec, 'echec', attendu),
  );

  const retourOk = 'covoitcampus://auth?code=code-secret';

  test(
    'le code est échangé contre un jeton, sans passer dans une URL',
    () async {
      final navigateur = FauxNavigateur(retourOk);
      final service = creerService(navigateur);

      final utilisateur = await service.connecterAvecKeycloak();

      expect(
        navigateur.ouvertures.single,
        Uri.parse('http://api.test/auth/keycloak'),
      );
      expect(utilisateur.prenom, 'Sarah');
      expect(utilisateur.role, 'admin_etablissement');
      expect(await tokenStorage.read(), 'jeton');

      final echange = requetes.singleWhere(
        (r) => r.url.path.endsWith('/token'),
      );
      final corps = jsonDecode(echange.body) as Map<String, dynamic>;
      expect(corps['code'], 'code-secret');
      expect(corps['appareil'], await tokenStorage.nomAppareil());
      for (final requete in requetes) {
        expect(requete.url.toString(), isNot(contains('jeton')));
        expect(requete.url.toString(), isNot(contains('code-secret')));
      }
    },
  );

  for (final (statut, attendu) in [
    (401, EchecConnexion.expiree),
    (403, EchecConnexion.accesRefuse),
    (422, EchecConnexion.expiree),
    (429, EchecConnexion.tropDeTentatives),
    (500, EchecConnexion.indisponible),
  ]) {
    test('échange refusé avec $statut : ${attendu.name}', () async {
      final service = creerService(
        FauxNavigateur(retourOk),
        reponses: {
          '/api/v1/auth/token': () =>
              http.Response('{"message":"Refus"}', statut),
        },
      );

      await expectLater(service.connecterAvecKeycloak(), echec(attendu));
      expect(await tokenStorage.read(), isNull);
    });
  }

  for (final (raison, attendu) in [
    ('compte_banni', EchecConnexion.accesRefuse),
    ('compte_suspendu', EchecConnexion.accesRefuse),
    ('email_non_verifie', EchecConnexion.accesRefuse),
    ('universite_inconnue', EchecConnexion.accesRefuse),
    ('session_expiree', EchecConnexion.expiree),
    ('keycloak_indisponible', EchecConnexion.indisponible),
    ('connexion_annulee', EchecConnexion.annulee),
  ]) {
    test('deep link erreur=$raison : ${attendu.name}', () async {
      final service = creerService(
        FauxNavigateur('covoitcampus://auth?erreur=$raison&message=x'),
      );

      await expectLater(service.connecterAvecKeycloak(), echec(attendu));
    });
  }

  test('navigateur fermé, Keycloak en marche : annulation', () async {
    final service = creerService(FauxNavigateur());

    await expectLater(
      service.connecterAvecKeycloak(),
      echec(EchecConnexion.annulee),
    );
  });

  test('navigateur fermé, Keycloak éteint : indisponible', () async {
    final service = creerService(
      FauxNavigateur(),
      reponses: {'/connexion': () => throw http.ClientException('refusé')},
    );

    await expectLater(
      service.connecterAvecKeycloak(),
      echec(EchecConnexion.indisponible),
    );
  });

  test("navigateur fermé après trop d'essais : trop de tentatives", () async {
    final service = creerService(
      FauxNavigateur(),
      reponses: {'/auth/keycloak': () => http.Response('', 429)},
    );

    await expectLater(
      service.connecterAvecKeycloak(),
      echec(EchecConnexion.tropDeTentatives),
    );
  });

  test("API injoignable : le navigateur n'est pas ouvert", () async {
    final navigateur = FauxNavigateur(retourOk);
    final service = creerService(
      navigateur,
      reponses: {'/api/v1/health': () => throw http.ClientException('refusé')},
    );

    await expectLater(
      service.connecterAvecKeycloak(),
      echec(EchecConnexion.indisponible),
    );
    expect(navigateur.ouvertures, isEmpty);
  });

  test("création de compte : ouvre la page d'inscription", () async {
    final navigateur = FauxNavigateur('covoitcampus://auth?code=ok');
    final service = creerService(navigateur);

    await service.connecterAvecKeycloak(inscription: true);

    expect(
      navigateur.ouvertures.single,
      Uri.parse('http://api.test/auth/keycloak?inscription=1'),
    );
  });

  test('aucun navigateur sur le téléphone : indisponible', () async {
    final service = creerService(
      FauxNavigateur.avec(
        () async => throw PlatformException(code: 'NO_BROWSER'),
      ),
    );

    await expectLater(
      service.connecterAvecKeycloak(),
      echec(EchecConnexion.indisponible),
    );
  });

  test("profil illisible après l'échange : le jeton n'est pas gardé", () async {
    final service = creerService(
      FauxNavigateur(retourOk),
      reponses: {'/api/v1/user': () => http.Response('', 500)},
    );

    await expectLater(
      service.connecterAvecKeycloak(),
      echec(EchecConnexion.indisponible),
    );
    expect(await tokenStorage.read(), isNull);
  });

  test("le nom d'appareil reste le même entre deux lancements", () async {
    expect(
      await TokenStorage().nomAppareil(),
      await TokenStorage().nomAppareil(),
    );
  });
}
