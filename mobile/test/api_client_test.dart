import 'dart:convert';

import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late TokenStorage tokenStorage;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    tokenStorage = TokenStorage();
    await tokenStorage.save('abc');
  });

  test('une 422 donne une ValidationException champ par champ', () async {
    final client = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'message': 'Donnees invalides.',
            'errors': {
              'telephone': ['Numero invalide.', 'Autre message.'],
              'nom': ['Gere par Keycloak.'],
            },
          }),
          422,
        ),
      ),
    );

    await expectLater(
      client.patch('/v1/me', body: {'telephone': '123'}),
      throwsA(
        isA<ValidationException>()
            .having((e) => e.statusCode, 'statusCode', 422)
            .having((e) => e.erreurs, 'erreurs', {
              'telephone': 'Numero invalide.',
              'nom': 'Gere par Keycloak.',
            }),
      ),
    );
  });

  test('multipart envoie les champs, le fichier et le Bearer', () async {
    late http.Request recue;
    final client = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: MockClient((request) async {
        recue = request;
        return http.Response('{"ok":true}', 200);
      }),
    );

    await client.multipart(
      'POST',
      '/v1/me',
      champs: {'_method': 'PATCH', 'telephone': '0612345678'},
      fichiers: [
        http.MultipartFile.fromBytes('photo', [1, 2, 3], filename: 'photo.jpg'),
      ],
    );

    final corps = utf8.decode(recue.bodyBytes, allowMalformed: true);
    expect(recue.method, 'POST');
    expect(recue.headers['Authorization'], 'Bearer abc');
    expect(recue.headers['content-type'], startsWith('multipart/form-data'));
    expect(corps, contains('name="_method"'));
    expect(corps, contains('name="photo"; filename="photo.jpg"'));
  });
}
