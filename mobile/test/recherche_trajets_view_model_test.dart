import 'package:covoit_campus/models/adresse.dart';
import 'package:covoit_campus/models/trajet_trouve.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/trajet_service.dart';
import 'package:covoit_campus/view_models/publier_trajet_view_model.dart';
import 'package:covoit_campus/view_models/recherche_trajets_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

const bidart = Adresse(
  libelle: 'Place Sauveur Atchoarena 64210 Bidart',
  ville: 'Bidart',
  latitude: 43.43,
  longitude: -1.59,
);

const montaury = Adresse(
  libelle: 'Campus Montaury',
  ville: 'Anglet',
  latitude: 43.48,
  longitude: -1.51,
  idCampus: 2,
);

TrajetTrouve trajet(int id) => TrajetTrouve(
  idTrajet: id,
  villeDepart: 'Bidart',
  villeArrivee: 'Anglet',
  campusArrivee: 'Montaury',
  dateHeureDepart: DateTime(2026, 12, 21, 7, 30),
  dateHeureArrivee: DateTime(2026, 12, 21, 7, 55),
  placesLibres: 2,
);

/// Faux service : garde les critères reçus et renvoie les réponses prévues.
class FauxTrajetService implements TrajetService {
  FauxTrajetService(this.reponses);

  final List<Future<PageRecherche> Function()> reponses;
  final appels = <Map<String, Object?>>[];

  @override
  Future<PageRecherche> rechercher({
    required Adresse depart,
    required Adresse arrivee,
    required DateTime date,
    Heure? heure,
    Heure? heureArrivee,
    int places = 1,
    int page = 1,
  }) {
    appels.add({
      'depart': depart,
      'arrivee': arrivee,
      'date': date,
      'heure': heure,
      'heureArrivee': heureArrivee,
      'places': places,
      'page': page,
    });
    return reponses[appels.length - 1]();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Le 20/12/2026 à 18:00.
DateTime horloge() => DateTime(2026, 12, 20, 18);

void main() {
  /// Remplit les étapes jusqu'à l'heure (sans la valider).
  RechercheTrajetsViewModel jusquALHeure(
    FauxTrajetService service, {
    Adresse depart = bidart,
    Adresse arrivee = montaury,
  }) {
    final vm = RechercheTrajetsViewModel(service, horloge: horloge)
      ..choisirDepart(depart)
      ..valider()
      ..choisirArrivee(arrivee)
      ..valider()
      ..choisirDate(DateTime(2026, 12, 21))
      ..valider();
    expect(vm.etape, EtapeRecherche.heure);
    return vm;
  }

  test('étapes : départ et destination obligatoires, et différents', () {
    final vm = RechercheTrajetsViewModel(
      FauxTrajetService([]),
      horloge: horloge,
    );

    vm.valider();
    expect(vm.etape, EtapeRecherche.depart);
    expect(
      vm.erreur(RechercheTrajetsViewModel.champDepart),
      'Choisissez une adresse de départ.',
    );

    vm
      ..choisirDepart(montaury)
      ..valider()
      ..choisirArrivee(montaury)
      ..valider();
    expect(vm.etape, EtapeRecherche.destination);
    expect(
      vm.erreur(RechercheTrajetsViewModel.champArrivee),
      "L'arrivée doit être différente du départ.",
    );
  });

  test(
    'vers un campus : débuts de cours et heure_arrivee seule (exemple PO)',
    () async {
      final service = FauxTrajetService([
        () async =>
            PageRecherche(trajets: [trajet(1)], derniere: true, total: 1),
      ]);
      final vm = jusquALHeure(service);

      expect(vm.versUnCampus, isTrue);
      expect(vm.heuresFrequentes, PublierTrajetViewModel.debutsDeCours);

      vm
        ..choisirHeure((heure: 8, minute: 0))
        ..valider();
      await pumpEventQueue();

      expect(vm.etape, EtapeRecherche.resultats);
      expect(vm.etat, EtatResultats.succes);
      expect(service.appels.single['heureArrivee'], (heure: 8, minute: 0));
      expect(service.appels.single['heure'], isNull);
      expect(vm.resultats.single.idTrajet, 1);
    },
  );

  test('depuis un campus : fins de cours et heure seule', () async {
    final service = FauxTrajetService([
      () async => const PageRecherche(trajets: [], derniere: true, total: 0),
    ]);
    final vm = jusquALHeure(service, depart: montaury, arrivee: bidart);

    expect(vm.versUnCampus, isFalse);
    expect(vm.heuresFrequentes, PublierTrajetViewModel.finsDeCours);

    vm
      ..choisirHeure((heure: 17, minute: 15))
      ..valider();
    await pumpEventQueue();

    expect(service.appels.single['heure'], (heure: 17, minute: 15));
    expect(service.appels.single['heureArrivee'], isNull);
    // A1 : liste vide, pas une erreur
    expect(vm.etat, EtatResultats.succes);
    expect(vm.resultats, isEmpty);
  });

  test("changer de destination efface l'heure qui n'a plus le même sens", () {
    final vm = jusquALHeure(FauxTrajetService([]))
      ..choisirHeure((heure: 8, minute: 0));

    vm.choisirArrivee(bidart);

    expect(vm.heure, isNull);
  });

  test('heure obligatoire, et pas un cours déjà commencé', () {
    final vm = jusquALHeure(FauxTrajetService([]));

    vm.valider();
    expect(
      vm.erreur(RechercheTrajetsViewModel.champHeure),
      "Choisissez l'heure de votre cours.",
    );

    vm
      ..choisirDate(DateTime(2026, 12, 20))
      ..choisirHeure((heure: 8, minute: 0))
      ..valider();
    expect(vm.etape, EtapeRecherche.heure);
    expect(
      vm.erreur(RechercheTrajetsViewModel.champHeure),
      contains('déjà commencé'),
    );
  });

  test('pagination : la page suivante s’ajoute à la liste', () async {
    final service = FauxTrajetService([
      () async =>
          PageRecherche(trajets: [trajet(1)], derniere: false, total: 2),
      () async => PageRecherche(trajets: [trajet(2)], derniere: true, total: 2),
    ]);
    final vm = jusquALHeure(service)
      ..choisirHeure((heure: 8, minute: 0))
      ..valider();
    await pumpEventQueue();
    expect(vm.aUneSuite, isTrue);

    await vm.chargerSuite();

    expect(service.appels.last['page'], 2);
    expect([for (final t in vm.resultats) t.idTrajet], [1, 2]);
    expect(vm.aUneSuite, isFalse);
    expect(vm.total, 2);
  });

  test(
    '422 de l’API : retour à l’étape concernée, message dessous (A2)',
    () async {
      final service = FauxTrajetService([
        () async => throw ValidationException('Données invalides.', {
          'date': 'La date ne peut pas être passée.',
        }),
      ]);
      final vm = jusquALHeure(service)
        ..choisirHeure((heure: 8, minute: 0))
        ..valider();
      await pumpEventQueue();

      expect(vm.etape, EtapeRecherche.date);
      expect(
        vm.erreur(RechercheTrajetsViewModel.champDate),
        'La date ne peut pas être passée.',
      );
    },
  );

  test('erreur réseau : état erreur, puis « Réessayer »', () async {
    final service = FauxTrajetService([
      () async => throw ApiException(503, 'Service indisponible.'),
      () async => PageRecherche(trajets: [trajet(1)], derniere: true, total: 1),
    ]);
    final vm = jusquALHeure(service)
      ..choisirHeure((heure: 8, minute: 0))
      ..valider();
    await pumpEventQueue();
    expect(vm.etat, EtatResultats.erreur);
    expect(vm.erreurResultats, 'Service indisponible.');

    await vm.reessayer();

    expect(vm.etat, EtatResultats.succes);
  });

  test('places : 1 par défaut, entre 1 et le maximum', () {
    final vm = RechercheTrajetsViewModel(
      FauxTrajetService([]),
      horloge: horloge,
    );

    vm.retirerPlace();
    expect(vm.places, 1);
    for (var i = 0; i < 10; i++) {
      vm.ajouterPlace();
    }
    expect(vm.places, RechercheTrajetsViewModel.placesMax);
  });
}
