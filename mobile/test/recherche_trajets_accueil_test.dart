import 'package:covoit_campus/models/adresse.dart';
import 'package:covoit_campus/services/trajet_service.dart';
import 'package:covoit_campus/view_models/recherche_trajets_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

const montaury = Adresse(
  libelle: 'Campus Montaury',
  ville: 'Anglet',
  latitude: 43.48,
  longitude: -1.51,
  idCampus: 2,
);

/// Aucun appel à l'API dans ces tests.
class FauxTrajetService implements TrajetService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

RechercheTrajetsViewModel nouveau() => RechercheTrajetsViewModel(
  FauxTrajetService(),
  horloge: () => DateTime(2026, 12, 20, 18),
);

void main() {
  test('champ de l’accueil : l’étape se ferme une fois validée', () {
    final vm = nouveau()..commencer(EtapeRecherche.destination, seule: true);

    vm.choisirArrivee(montaury);

    expect(vm.valider(), isTrue);
    // le retour depuis cette étape ferme aussi l'écran
    vm.commencer(EtapeRecherche.destination, seule: true);
    expect(vm.retour(), isFalse);
  });

  test('date depuis l’accueil : continue jusqu’à l’heure, puis se ferme', () {
    final vm = nouveau()
      ..choisirArrivee(montaury)
      ..commencer(EtapeRecherche.date, seule: true)
      ..choisirDate(DateTime(2026, 12, 21));

    expect(vm.valider(), isFalse);
    expect(vm.etape, EtapeRecherche.heure);

    vm.choisirHeure((heure: 8, minute: 0));
    expect(vm.valider(), isTrue);
  });

  test(
    '« Rechercher » de l’accueil : première étape incomplète et son message',
    () {
      final vm = nouveau()..lancer();

      expect(vm.etape, EtapeRecherche.depart);
      expect(
        vm.erreur(RechercheTrajetsViewModel.champDepart),
        'Choisissez une adresse de départ.',
      );
    },
  );

  test('onboarding : parcours complet depuis le départ', () {
    final vm = nouveau()..commencer(EtapeRecherche.depart);

    vm.choisirDepart(
      const Adresse(
        libelle: 'Bidart',
        ville: 'Bidart',
        latitude: 43.43,
        longitude: -1.59,
      ),
    );

    expect(vm.valider(), isFalse);
    expect(vm.etape, EtapeRecherche.destination);
  });
}
