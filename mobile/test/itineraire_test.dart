import 'dart:convert';

import 'package:covoit_campus/models/itineraire.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/itineraire_service.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';

const reponse = {
  'data': {
    'distance_km': 23.46,
    'duree_estimee_minutes': 26,
    'date_heure_depart': '2026-12-20T08:00:00+01:00',
    'date_heure_arrivee': '2026-12-20T08:25:30+01:00',
    'points_rendez_vous': [
      {
        'ordre_passage': 1,
        'latitude_point': 43.45,
        'longitude_point': -1.5,
        'minutes_depuis_depart': 10,
        'heure_passage': '2026-12-20T08:10:00+01:00',
      },
    ],
    'trace': [
      [43.493, -1.475],
      [43.45, -1.5],
      [43.483, -1.559],
    ],
  },
};

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  ItineraireService creerService(MockClient backend) => ItineraireService(
    ApiClient(tokenStorage: TokenStorage(), httpClient: backend),
  );

  test('décode la réponse et formate distance et durée', () {
    final itineraire = Itineraire.fromJson(
      reponse['data']! as Map<String, dynamic>,
    );

    expect(itineraire.distanceAffichee, '23,5 km');
    expect(itineraire.dureeAffichee, '26 min');
    expect(itineraire.trace.first, const LatLng(43.493, -1.475));
    expect(itineraire.pointsRendezVous.single.minutesDepuisDepart, 10);
    expect(
      itineraire.pointsRendezVous.single.heurePassage,
      DateTime.utc(2026, 12, 20, 7, 10),
    );
  });

  test('durée de plus d\'une heure', () {
    const itineraire = Itineraire(distanceKm: 95, dureeMinutes: 65);
    expect(itineraire.dureeAffichee, '1 h 05');
  });

  test('envoie départ, points et arrivée à /v1/itineraires', () async {
    late http.Request recue;
    final service = creerService(
      MockClient((request) async {
        recue = request;
        return http.Response(jsonEncode(reponse), 200);
      }),
    );

    final itineraire = await service.calculer(
      depart: const LatLng(43.493, -1.475),
      arrivee: const LatLng(43.483, -1.559),
      pointsRendezVous: const [LatLng(43.45, -1.5)],
    );

    expect(recue.method, 'POST');
    expect(recue.url.path, '/api/v1/itineraires');
    expect(jsonDecode(recue.body), {
      'latitude_depart': 43.493,
      'longitude_depart': -1.475,
      'latitude_arrivee': 43.483,
      'longitude_arrivee': -1.559,
      'points_rendez_vous': [
        {'latitude_point': 43.45, 'longitude_point': -1.5},
      ],
    });
    expect(itineraire.dureeMinutes, 26);
  });

  test('OSRM indisponible : message lisible du serveur (503)', () async {
    final service = creerService(
      MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'Calcul indisponible, reessayez.'}),
          503,
        ),
      ),
    );

    await expectLater(
      service.calculer(
        depart: const LatLng(43.493, -1.475),
        arrivee: const LatLng(43.483, -1.559),
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 503)
            .having(
              (e) => e.message,
              'message',
              'Calcul indisponible, reessayez.',
            ),
      ),
    );
  });
}
