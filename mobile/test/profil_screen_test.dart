import 'dart:async';

import 'package:covoit_campus/models/profil.dart';
import 'package:covoit_campus/models/vehicule.dart';
import 'package:covoit_campus/screens/profil_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/profil_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/profil_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Faux service : renvoie les réponses prévues, dans l'ordre.
class FauxProfilService implements ProfilService {
  FauxProfilService(this.reponses);

  final List<Future<Profil> Function()> reponses;
  int _appels = 0;

  @override
  Future<Profil> fetchMe() => reponses[_appels++]();

  // Les autres méthodes (ex. modifier) ne servent pas dans ces tests.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const sarah = Profil(
  id: 1,
  nom: 'Legrand',
  prenom: 'Sarah',
  emailUniversitaire: 'sarah.legrand@univ-pau.fr',
  typeMembre: 'étudiant',
  universite: 'UPPA',
  campus: 'Montaury',
);

const conductrice = Profil(
  id: 2,
  nom: 'Legrand',
  prenom: 'Sarah',
  emailUniversitaire: 'sarah.legrand@univ-pau.fr',
  typeMembre: 'étudiant',
  universite: 'UPPA',
  vehicules: [
    Vehicule(
      plaqueImmatriculation: 'AB-123-CD',
      marque: 'Renault',
      modele: 'Clio',
      couleur: 'Bleu',
      nbPlaces: 4,
    ),
  ],
);

void main() {
  Future<void> afficher(WidgetTester tester, ProfilViewModel vm) async {
    // Taille d'un téléphone (360 x 800).
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ChangeNotifierProvider.value(
          value: vm,
          child: const ProfilScreen(),
        ),
      ),
    );
  }

  testWidgets('état chargement', (tester) async {
    final reponse = Completer<Profil>();
    final vm = ProfilViewModel(FauxProfilService([() => reponse.future]));
    await afficher(tester, vm);

    unawaited(vm.charger());
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    reponse.complete(sarah);
    await tester.pump();
  });

  testWidgets('état erreur puis « Réessayer » (E1)', (tester) async {
    final vm = ProfilViewModel(
      FauxProfilService([
        () async =>
            throw ApiException(null, 'Impossible de joindre le serveur.'),
        () async => sarah,
      ]),
    );
    await afficher(tester, vm);

    await vm.charger();
    await tester.pump();
    expect(find.text('Impossible de joindre le serveur.'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Sarah L.'), findsOneWidget);
  });

  testWidgets('état succès : non conducteur + accessibilité', (tester) async {
    final semantique = tester.ensureSemantics();
    final vm = ProfilViewModel(FauxProfilService([() async => sarah]));
    await afficher(tester, vm);

    await vm.charger();
    await tester.pumpAndSettle();

    expect(find.text('Sarah L.'), findsOneWidget);
    expect(find.text('Étudiant - Campus Montaury'), findsOneWidget);
    expect(find.text('sarah.legrand@univ-pau.fr • UPPA'), findsOneWidget);
    expect(find.text('Devenir conducteur'), findsOneWidget);

    // Mêmes règles que l'Accessibility Scanner.
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantique.dispose();
  });

  testWidgets('état succès : conducteur (bloc véhicule)', (tester) async {
    final vm = ProfilViewModel(FauxProfilService([() async => conductrice]));
    await afficher(tester, vm);

    await vm.charger();
    await tester.pumpAndSettle();

    expect(find.text('Mes véhicules'), findsOneWidget);
    expect(find.text('Renault Clio · Bleu · 4 places'), findsOneWidget);
    expect(find.text('Devenir conducteur'), findsNothing);
  });
}
