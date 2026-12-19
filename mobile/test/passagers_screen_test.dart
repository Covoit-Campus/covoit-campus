import 'dart:async';

import 'package:covoit_campus/models/mon_trajet.dart';
import 'package:covoit_campus/models/passager.dart';
import 'package:covoit_campus/screens/passagers_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/trajet_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/passagers_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Faux service : renvoie les réponses prévues, dans l'ordre.
class FauxTrajetService implements TrajetService {
  FauxTrajetService(this.reponses);

  final List<Future<List<Passager>> Function()> reponses;
  int _appels = 0;

  @override
  Future<List<Passager>> fetchPassagers(int idTrajet) => reponses[_appels++]();

  // Les autres méthodes ne servent pas dans ces tests.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final lea = Passager(
  idReservation: 5,
  idPassager: 12,
  prenom: 'Léa',
  nom: 'Durand',
  nbPlaces: 2,
  point: PointMontee(
    ordre: 1,
    adresse: 'Gare de Biarritz',
    heurePassage: DateTime(2026, 12, 20, 8, 10),
  ),
);

const tom = Passager(
  idReservation: 6,
  idPassager: 13,
  prenom: 'Tom',
  nom: 'Martin',
  nbPlaces: 1,
);

/// Trajet de demain à 08:15, Bidart → Campus Montaury.
MonTrajet trajetDeDemain() {
  final demain = DateTime.now().add(const Duration(days: 1));
  return MonTrajet(
    idTrajet: 42,
    dateHeureDepart: DateTime(demain.year, demain.month, demain.day, 8, 15),
    villeDepart: 'Bidart',
    villeArrivee: 'Anglet',
    campusArrivee: 'Montaury',
    placesLibres: 1,
    statut: MonTrajet.statutPublie,
  );
}

void main() {
  Future<PassagersViewModel> afficher(
    WidgetTester tester,
    List<Future<List<Passager>> Function()> reponses, {
    MonTrajet? trajet,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final vm = PassagersViewModel(FauxTrajetService(reponses), 42);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ChangeNotifierProvider.value(
          value: vm,
          child: PassagersScreen(trajet: trajet),
        ),
      ),
    );
    return vm;
  }

  testWidgets('liste : en-tête, titre, nom court, rendez-vous, places', (
    tester,
  ) async {
    final semantique = tester.ensureSemantics();
    final vm = await afficher(tester, [
      () async => [lea, tom],
    ], trajet: trajetDeDemain());

    await vm.charger();
    await tester.pumpAndSettle();

    // En-tête du trajet (maquette 121)
    expect(find.text('Votre trajet de demain · 08:15'), findsOneWidget);
    expect(find.text('Bidart'), findsOneWidget);
    expect(find.text('Campus Montaury'), findsOneWidget);

    expect(find.text('Passagers confirmés (2)'), findsOneWidget);
    expect(find.text('Léa D.'), findsOneWidget);
    expect(find.text('Monte à Gare de Biarritz · 08:10'), findsOneWidget);
    expect(find.text('2 places'), findsOneWidget);
    expect(find.text('Tom M.'), findsOneWidget);
    expect(find.text('Monte au départ'), findsOneWidget);
    expect(find.text('1 place'), findsOneWidget);
    expect(find.text('TM'), findsOneWidget);
    // A2 : pas de bouton de contact avant la messagerie (V2)
    expect(find.textContaining('Contacter'), findsNothing);

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantique.dispose();
  });

  testWidgets('sans trajet transmis : pas d\'en-tête', (tester) async {
    final vm = await afficher(tester, [
      () async => [tom],
    ]);

    await vm.charger();
    await tester.pumpAndSettle();

    expect(find.textContaining('Votre trajet'), findsNothing);
    expect(find.text('Passagers confirmés (1)'), findsOneWidget);
  });

  testWidgets('liste vide : message (A1), en-tête gardé', (tester) async {
    final vm = await afficher(tester, [
      () async => <Passager>[],
    ], trajet: trajetDeDemain());

    await vm.charger();
    await tester.pumpAndSettle();

    expect(find.text("Aucun passager pour l'instant"), findsOneWidget);
    expect(find.text('Votre trajet de demain · 08:15'), findsOneWidget);
    expect(find.textContaining('Passagers confirmés'), findsNothing);
  });

  testWidgets('chargement', (tester) async {
    final reponse = Completer<List<Passager>>();
    final vm = await afficher(tester, [() => reponse.future]);

    unawaited(vm.charger());
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    reponse.complete(const []);
    await tester.pump();
  });

  testWidgets('erreur puis « Réessayer »', (tester) async {
    final vm = await afficher(tester, [
      () async => throw ApiException(403, 'Action non autorisée.'),
      () async => [tom],
    ]);

    await vm.charger();
    await tester.pump();
    expect(find.text('Action non autorisée.'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Tom M.'), findsOneWidget);
  });
}
