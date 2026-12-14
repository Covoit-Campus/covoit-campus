import 'dart:async';

import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/auth_service.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/view_models/auth_view_model.dart';
import 'package:covoit_campus/view_models/connexion_view_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/faux_backend.dart';
import 'helpers/faux_navigateur.dart';

void main() {
  late TokenStorage tokenStorage;
  late AuthViewModel auth;

  ConnexionViewModel creerViewModel(FauxNavigateur navigateur) {
    final client = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: fauxBackend(),
    );
    auth = AuthViewModel(
      AuthService(client, tokenStorage, navigateur: navigateur),
      client,
    );
    return ConnexionViewModel(auth);
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    tokenStorage = TokenStorage();
  });

  test('succès : en cours, puis connecté', () async {
    final vm = creerViewModel(FauxNavigateur('covoitcampus://auth?code=ok'));
    final etats = <EtatConnexion>[];
    vm.addListener(() => etats.add(vm.etat));

    await vm.seConnecter();

    expect(etats, [EtatConnexion.enCours, EtatConnexion.succes]);
    expect(auth.estConnecte, isTrue);
  });

  for (final (lien, etat, avecMessage) in [
    (
      'covoitcampus://auth?erreur=compte_banni',
      EtatConnexion.accesRefuse,
      true,
    ),
    (
      'covoitcampus://auth?erreur=keycloak_indisponible',
      EtatConnexion.indisponible,
      true,
    ),
    ('covoitcampus://auth?erreur=session_expiree', EtatConnexion.initial, true),
    (
      'covoitcampus://auth?erreur=connexion_annulee',
      EtatConnexion.annule,
      false,
    ),
  ]) {
    test('$lien : ${etat.name}', () async {
      final vm = creerViewModel(FauxNavigateur(lien));

      await vm.seConnecter();

      expect(vm.etat, etat);
      expect(vm.message != null, avecMessage);
      expect(auth.estConnecte, isFalse);
    });
  }

  test("essai abandonné : le résultat est ignoré et le jeton effacé", () async {
    final reponse = Completer<Uri?>();
    final vm = creerViewModel(FauxNavigateur.avec(() => reponse.future));

    final essai = vm.seConnecter();
    vm.revenirAuChoix();
    reponse.complete(Uri.parse('covoitcampus://auth?code=ok'));
    await essai;

    expect(vm.etat, EtatConnexion.initial);
    expect(auth.estConnecte, isFalse);
    expect(await tokenStorage.read(), isNull);
  });
}
