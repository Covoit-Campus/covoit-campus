import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/profil_service.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/view_models/profil_view_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const reponseMe = '''
{"data": {
  "id_utilisateur": 1, "nom": "TEST", "prenom": "Utilisateur",
  "email_universitaire": "test@etud.univ-pau.fr",
  "photo_url": null, "telephone": null, "description": null,
  "type_membre": "etudiant", "role_utilisateur": "membre",
  "universite": {"id_universite": 1, "nom_univ": "UPPA"},
  "campus": null, "voitures": []
}}
''';

void main() {
  ProfilViewModel creerViewModel(MockClient fakeBackend) {
    final client = ApiClient(
      tokenStorage: TokenStorage(),
      httpClient: fakeBackend,
    );
    return ProfilViewModel(ProfilService(client));
  }

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('chargement puis succès', () async {
    final vm = creerViewModel(
      MockClient((request) async {
        expect(request.url.path, '/api/v1/me');
        return http.Response(reponseMe, 200);
      }),
    );

    final appel = vm.charger();
    expect(vm.etat, ProfilEtat.chargement);

    await appel;
    expect(vm.etat, ProfilEtat.succes);
    expect(vm.profil?.nomComplet, 'Utilisateur TEST');
  });

  test('erreur serveur puis « Réessayer » réussi (E1)', () async {
    var nbAppels = 0;
    final vm = creerViewModel(
      MockClient((_) async {
        nbAppels++;
        return nbAppels == 1
            ? http.Response('{"message":"Erreur interne"}', 500)
            : http.Response(reponseMe, 200);
      }),
    );

    await vm.charger();
    expect(vm.etat, ProfilEtat.erreur);
    expect(vm.messageErreur, 'Erreur interne');

    await vm.reessayer();
    expect(vm.etat, ProfilEtat.succes);
    expect(nbAppels, 2);
  });
}
