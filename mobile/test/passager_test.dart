import 'dart:convert';

import 'package:covoit_campus/models/passager.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/services/trajet_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const reponse = {
  'data': [
    {
      'id_reservation': 5,
      'id_passager': 12,
      'prenom': 'Lea',
      'nom': 'Durand',
      'photo_url': null,
      'nb_places_reservees': 2,
      'point_rendez_vous': {
        'ordre_passage': 1,
        'adresse_point': 'Gare de Biarritz',
        'heure_passage': '2026-12-20T08:10:00+01:00',
      },
      'note': null,
    },
    {
      'id_reservation': 6,
      'id_passager': 13,
      'prenom': 'Tom',
      'nom': 'Martin',
      'photo_url': 'http://localhost:8000/storage/photos/13.webp',
      'nb_places_reservees': 1,
      'point_rendez_vous': null,
      'note': null,
    },
  ],
};

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('décode un passager avec et sans point de rendez-vous', () {
    final data = reponse['data']!;
    final lea = Passager.fromJson(data[0]);
    final tom = Passager.fromJson(data[1]);

    expect(lea.nomComplet, 'Lea Durand');
    expect(lea.initiales, 'LD');
    expect(lea.placesAffichees, '2 places');
    expect(lea.point?.adresse, 'Gare de Biarritz');
    expect(
      lea.point?.heurePassage,
      DateTime.utc(2026, 12, 20, 7, 10).toLocal(),
    );
    expect(lea.note, isNull);
    expect(tom.placesAffichees, '1 place');
    expect(tom.point, isNull);
  });

  test('fetchPassagers appelle /v1/trajets/{id}/passagers', () async {
    late http.Request recue;
    final service = TrajetService(
      ApiClient(
        tokenStorage: TokenStorage(),
        httpClient: MockClient((request) async {
          recue = request;
          return http.Response(jsonEncode(reponse), 200);
        }),
      ),
    );

    final passagers = await service.fetchPassagers(42);

    expect(recue.url.path, '/api/v1/trajets/42/passagers');
    expect(passagers, hasLength(2));
  });
}
