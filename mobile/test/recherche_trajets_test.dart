import 'dart:convert';

import 'package:covoit_campus/models/adresse.dart';
import 'package:covoit_campus/models/trajet_trouve.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/services/trajet_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const bidart = Adresse(
  libelle: 'Place Sauveur Atchoarena 64210 Bidart',
  ville: 'Bidart',
  codePostal: '64210',
  latitude: 43.43,
  longitude: -1.59,
);

const montaury = Adresse(
  libelle: 'Campus Montaury',
  ville: 'Anglet',
  codePostal: '64600',
  latitude: 43.48,
  longitude: -1.51,
  idCampus: 2,
  adresseCampus: '2 allée du Parc Montaury, 64600 Anglet',
);

/// Trajet tel que l'API l'envoie à un membre connecté.
const trajetConnecte = {
  'id_trajet': 7,
  'ville_depart': 'Bidart',
  'campus_depart': null,
  'ville_arrivee': 'Anglet',
  'campus_arrivee': 'Montaury',
  'date_heure_depart': '2026-12-21T07:30:00+01:00',
  'date_heure_arrivee': '2026-12-21T07:55:00+01:00',
  'nb_places_passagers_libres': 2,
  'conducteur': {'id_utilisateur': 3, 'prenom': 'Lucas', 'photo_url': null},
};

Map<String, dynamic> page(List<Object> data, {int page = 1, int last = 1}) => {
  'data': data,
  'meta': {'current_page': page, 'last_page': last, 'total': data.length},
};

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  /// Service branché sur un faux serveur qui garde la dernière requête.
  (TrajetService, http.Request Function()) service(Map<String, dynamic> rep) {
    http.Request? recue;
    final s = TrajetService(
      ApiClient(
        tokenStorage: TokenStorage(),
        httpClient: MockClient((request) async {
          recue = request;
          return http.Response(jsonEncode(rep), 200);
        }),
      ),
    );
    return (s, () => recue!);
  }

  test('TrajetTrouve : connecté, avec identifiant et conducteur', () {
    final t = TrajetTrouve.fromJson(trajetConnecte);

    expect(t.idTrajet, 7);
    expect(t.depart, 'Bidart');
    expect(t.arrivee, 'Campus Montaury');
    expect(t.dateHeureArrivee, DateTime.utc(2026, 12, 21, 6, 55).toLocal());
    expect(t.placesLibres, 2);
    expect(t.conducteur?.prenom, 'Lucas');
    expect(t.conducteur?.initiale, 'L');
  });

  test('TrajetTrouve : sans connexion, ni identifiant ni conducteur', () {
    final json = Map<String, dynamic>.of(trajetConnecte)
      ..remove('id_trajet')
      ..remove('conducteur');
    final t = TrajetTrouve.fromJson(json);

    expect(t.idTrajet, isNull);
    expect(t.conducteur, isNull);
  });

  test(
    'vers un campus : id_campus_arrivee et heure_arrivee (exemple PO)',
    () async {
      final (s, requete) = service(page([trajetConnecte]));

      final resultat = await s.rechercher(
        depart: bidart,
        arrivee: montaury,
        date: DateTime(2026, 12, 21),
        heureArrivee: (heure: 8, minute: 0),
      );

      final q = requete().url.queryParameters;
      expect(requete().url.path, '/api/v1/trajets');
      expect(q['ville_depart'], 'Bidart');
      expect(q['id_campus_arrivee'], '2');
      expect(q.containsKey('ville_arrivee'), isFalse);
      expect(q['date'], '2026-12-21');
      expect(q['heure_arrivee'], '08:00');
      expect(q.containsKey('heure'), isFalse);
      expect(q['places'], '1');
      expect(q['page'], '1');
      expect(resultat.trajets.single.idTrajet, 7);
      expect(resultat.derniere, isTrue);
      expect(resultat.total, 1);
    },
  );

  test('depuis un campus : id_campus_depart et heure', () async {
    final (s, requete) = service(page([], page: 1, last: 3));

    final resultat = await s.rechercher(
      depart: montaury,
      arrivee: bidart,
      date: DateTime(2026, 1, 5),
      heure: (heure: 17, minute: 15),
      places: 2,
      page: 2,
    );

    final q = requete().url.queryParameters;
    expect(q['id_campus_depart'], '2');
    expect(q['ville_arrivee'], 'Bidart');
    expect(q['date'], '2026-01-05');
    expect(q['heure'], '17:15');
    expect(q.containsKey('heure_arrivee'), isFalse);
    expect(q['places'], '2');
    expect(q['page'], '2');
    expect(resultat.derniere, isFalse);
  });

  test('ville avec accent et espace bien encodée', () async {
    final (s, requete) = service(page([]));

    await s.rechercher(
      depart: const Adresse(
        libelle: 'Saint-Pée-sur-Nivelle',
        ville: 'Saint-Pée-sur-Nivelle',
        latitude: 43.35,
        longitude: -1.55,
      ),
      arrivee: bidart,
      date: DateTime(2026, 12, 21),
    );

    expect(
      requete().url.queryParameters['ville_depart'],
      'Saint-Pée-sur-Nivelle',
    );
  });
}
