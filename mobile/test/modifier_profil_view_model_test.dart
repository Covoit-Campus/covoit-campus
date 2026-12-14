import 'dart:convert';

import 'package:covoit_campus/models/profil.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/profil_service.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/view_models/modifier_profil_view_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const profilInitial = Profil(
  id: 1,
  nom: 'TEST',
  prenom: 'Utilisateur',
  emailUniversitaire: 'test@etud.univ-pau.fr',
  typeMembre: 'etudiant',
  universite: 'UPPA',
);

String reponseProfil({String? telephone, String? genre}) => jsonEncode({
  'data': {
    'id_utilisateur': 1,
    'nom': 'TEST',
    'prenom': 'Utilisateur',
    'email_universitaire': 'test@etud.univ-pau.fr',
    'genre': genre,
    'photo_url': null,
    'telephone': telephone,
    'description': null,
    'type_membre': 'etudiant',
    'universite': {'id_universite': 1, 'nom_univ': 'UPPA'},
    'campus': null,
    'voitures': [],
  },
});

void main() {
  late List<http.Request> requetes;

  ModifierProfilViewModel creerViewModel(
    Future<http.Response> Function(http.Request) backend,
  ) {
    requetes = [];
    final client = ApiClient(
      tokenStorage: TokenStorage(),
      httpClient: MockClient((request) {
        requetes.add(request);
        return backend(request);
      }),
    );
    return ModifierProfilViewModel(ProfilService(client), profilInitial);
  }

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('saisie invalide : erreur sous le champ, aucun appel serveur', () async {
    final vm = creerViewModel((_) async => http.Response('', 500));

    vm.changerTelephone('123');
    vm.changerDescription('a' * 501);
    final ok = await vm.enregistrer();

    expect(ok, isFalse);
    expect(vm.erreur('telephone'), ReglesProfil.messageTelephone);
    expect(vm.erreur('description'), ReglesProfil.messageDescription);
    expect(requetes, isEmpty);
  });

  test('422 du serveur : message affiché sous le bon champ', () async {
    final vm = creerViewModel(
      (_) async => http.Response(
        jsonEncode({
          'message': 'Donnees invalides.',
          'errors': {
            'genre': ['Le genre doit etre Femme, Homme ou Autre.'],
          },
        }),
        422,
      ),
    );

    vm.changerGenre('Femme');
    final ok = await vm.enregistrer();

    expect(ok, isFalse);
    expect(vm.erreur('genre'), 'Le genre doit etre Femme, Homme ou Autre.');
    expect(vm.erreurGenerale, isNull);
  });

  test('sans photo : PATCH en JSON puis profil mis à jour', () async {
    final vm = creerViewModel(
      (_) async => http.Response(
        reponseProfil(telephone: '06 12 34 56 78', genre: 'Homme'),
        200,
      ),
    );

    vm.changerGenre('Homme');
    vm.changerTelephone(' 0612345678 ');
    expect(vm.aDesModifications, isTrue);
    final ok = await vm.enregistrer();

    expect(ok, isTrue);
    expect(requetes.single.method, 'PATCH');
    expect(requetes.single.url.path, '/api/v1/me');
    expect(jsonDecode(requetes.single.body), {
      'genre': 'Homme',
      'telephone': '0612345678',
      'description': null,
    });
    expect(vm.profilMisAJour?.telephone, '06 12 34 56 78');
  });

  test('avec photo : POST multipart avec _method=PATCH', () async {
    final vm = creerViewModel((_) async => http.Response(reponseProfil(), 200));

    vm.choisirPhoto([1, 2, 3], 'selfie.jpg');
    final ok = await vm.enregistrer();

    final corps = utf8.decode(requetes.single.bodyBytes, allowMalformed: true);
    expect(ok, isTrue);
    expect(requetes.single.method, 'POST');
    expect(corps, contains('name="_method"'));
    expect(corps, contains('PATCH'));
    expect(corps, contains('filename="selfie.jpg"'));
  });

  test('photo de plus de 5 Mo refusée sans appel serveur', () {
    final vm = creerViewModel((_) async => http.Response('', 500));

    vm.choisirPhoto(List.filled(ReglesProfil.photoMaxOctets + 1, 0), 'x.jpg');

    expect(vm.erreur('photo'), ReglesProfil.messagePhoto);
    expect(vm.photoOctets, isNull);
    expect(vm.aDesModifications, isFalse);
  });
}
