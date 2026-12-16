import 'dart:async';

import 'package:covoit_campus/models/vehicule.dart';
import 'package:covoit_campus/screens/vehicule_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/vehicule_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/vehicule_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Faux service : renvoie les réponses prévues, dans l'ordre.
class FauxVehiculeService implements VehiculeService {
  FauxVehiculeService(this.reponses);

  final List<Future<FicheVehiculeDonnees> Function()> reponses;
  final plaquesDemandees = <String>[];
  int _appels = 0;

  @override
  Future<FicheVehiculeDonnees> fetchVehicule(String plaque) {
    plaquesDemandees.add(plaque);
    return reponses[_appels++]();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const peugeot = Vehicule(
  plaqueImmatriculation: 'AB-123-CD',
  marque: 'Peugeot',
  modele: '208',
  annee: 2021,
  couleur: 'Blanc métallisé',
  nbPlaces: 4,
  vignetteCritair: '1',
);

void main() {
  Future<VehiculeViewModel> afficher(
    WidgetTester tester,
    List<Future<FicheVehiculeDonnees> Function()> reponses,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final vm = VehiculeViewModel(FauxVehiculeService(reponses), 'AB-123-CD');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ChangeNotifierProvider.value(
          value: vm,
          child: const VehiculeScreen(),
        ),
      ),
    );
    await vm.charger();
    await tester.pumpAndSettle();
    return vm;
  }

  testWidgets('le propriétaire voit sa fiche avec les actions (maquette 111)', (
    tester,
  ) async {
    await afficher(tester, [
      () async =>
          const FicheVehiculeDonnees(vehicule: peugeot, peutModifier: true),
    ]);

    expect(find.text('Mon véhicule'), findsOneWidget);
    expect(find.text('Peugeot 208'), findsOneWidget);
    expect(find.text('Blanc métallisé'), findsOneWidget);
    expect(find.text('2021'), findsOneWidget);
    expect(find.text('AB-123-CD'), findsOneWidget);
    expect(find.text('Catégorie 1'), findsOneWidget);
    expect(find.text('4 places'), findsOneWidget);
    expect(find.text('Modifier mon véhicule'), findsOneWidget);
    expect(find.text('Supprimer le véhicule'), findsOneWidget);

    // Les actions sont prévues en V2 : un message le dit.
    await tester.tap(find.text('Modifier mon véhicule'));
    await tester.pump();
    expect(find.text('Disponible dans une prochaine version.'), findsOneWidget);
  });

  testWidgets('un autre membre voit la fiche sans les actions (maquette 112)', (
    tester,
  ) async {
    await afficher(tester, [
      () async =>
          const FicheVehiculeDonnees(vehicule: peugeot, peutModifier: false),
    ]);

    expect(find.text('Véhicule'), findsOneWidget);
    expect(find.text('Peugeot 208'), findsOneWidget);
    // un autre membre ne voit pas la plaque
    expect(find.text('Immatriculation'), findsNothing);
    expect(find.text('AB-123-CD'), findsNothing);
    expect(find.text('Modifier mon véhicule'), findsNothing);
    expect(find.text('Supprimer le véhicule'), findsNothing);
  });

  testWidgets('les champs facultatifs absents ne sont pas affichés', (
    tester,
  ) async {
    await afficher(tester, [
      () async => const FicheVehiculeDonnees(
        vehicule: Vehicule(
          plaqueImmatriculation: 'ZZ-999-ZZ',
          marque: 'Renault',
          modele: 'Clio',
          nbPlaces: 1,
        ),
        peutModifier: true,
      ),
    ]);

    expect(find.text('Renault Clio'), findsOneWidget);
    expect(find.text('1 place'), findsOneWidget);
    expect(find.text('Couleur'), findsNothing);
    expect(find.text('Année'), findsNothing);
    expect(find.text("Crit'Air"), findsNothing);
  });

  testWidgets('véhicule introuvable puis Réessayer', (tester) async {
    await afficher(tester, [
      () async => throw ApiException(404, 'Ressource introuvable.'),
      () async =>
          const FicheVehiculeDonnees(vehicule: peugeot, peutModifier: true),
    ]);

    expect(
      find.text("Ce véhicule n'existe pas ou a été supprimé."),
      findsOneWidget,
    );

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Peugeot 208'), findsOneWidget);
  });

  testWidgets('erreur réseau affichée telle quelle', (tester) async {
    await afficher(tester, [
      () async => throw ApiException(null, 'Serveur injoignable.'),
    ]);

    expect(find.text('Serveur injoignable.'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  test('la fiche lit peut_modifier dans la réponse de TS18', () {
    final fiche = FicheVehiculeDonnees.fromJson({
      'plaque_immatriculation': 'AB-123-CD',
      'marque': 'Peugeot',
      'modele': '208',
      'annee': 2021,
      'couleur': 'Grise',
      'nb_places': 4,
      'vignette_critair': 1,
      'photo_url_voiture': null,
      'peut_modifier': true,
    }, plaque: 'AB-123-CD');

    expect(fiche.peutModifier, isTrue);
    expect(fiche.vehicule.vignetteCritair, '1');
    expect(
      FicheVehiculeDonnees.fromJson({
        'plaque_immatriculation': 'AB-123-CD',
        'marque': 'Peugeot',
        'modele': '208',
      }, plaque: 'AB-123-CD').peutModifier,
      isFalse,
    );

    // un autre membre ne reçoit pas la plaque (TS18) : la fiche se lit quand même
    final autre = FicheVehiculeDonnees.fromJson({
      'marque': 'Renault',
      'modele': 'Clio',
      'peut_modifier': false,
    }, plaque: 'ZZ-111-ZZ');
    expect(autre.vehicule.nomComplet, 'Renault Clio');
    expect(autre.peutModifier, isFalse);
  });

  test('le service appelle la bonne plaque', () async {
    final service = FauxVehiculeService([
      () async =>
          const FicheVehiculeDonnees(vehicule: peugeot, peutModifier: true),
    ]);
    final vm = VehiculeViewModel(service, 'AB-123-CD');
    final fin = Completer<void>();
    vm.addListener(() {
      if (vm.etat == VehiculeEtat.succes && !fin.isCompleted) fin.complete();
    });
    await vm.charger();
    await fin.future;
    expect(service.plaquesDemandees, ['AB-123-CD']);
  });
}
