import 'package:covoit_campus/models/adresse.dart';
import 'package:covoit_campus/models/heure.dart';
import 'package:covoit_campus/models/trajet_trouve.dart';
import 'package:covoit_campus/screens/recherche_trajets_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/trajet_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/recherche_trajets_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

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

final demain = () {
  final d = DateTime.now().add(const Duration(days: 1));
  return DateTime(d.year, d.month, d.day);
}();

/// Trajet de Lucas qui arrive à 07:55 (exemple de la TS).
TrajetTrouve trajetDeLucas({bool connecte = true}) => TrajetTrouve(
  idTrajet: connecte ? 7 : null,
  villeDepart: 'Bidart',
  villeArrivee: 'Anglet',
  campusArrivee: 'Montaury',
  dateHeureDepart: demain.add(const Duration(hours: 7, minutes: 30)),
  dateHeureArrivee: demain.add(const Duration(hours: 7, minutes: 55)),
  placesLibres: 2,
  conducteur: connecte
      ? const ConducteurTrouve(idUtilisateur: 3, prenom: 'Lucas')
      : null,
);

class FauxTrajetService implements TrajetService {
  FauxTrajetService(this.reponses);

  final List<Future<PageRecherche> Function()> reponses;
  int _appels = 0;

  @override
  Future<PageRecherche> rechercher({
    required Adresse depart,
    required Adresse arrivee,
    required DateTime date,
    Heure? heure,
    Heure? heureArrivee,
    int places = 1,
    int page = 1,
  }) => reponses[_appels++]();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  /// Affiche les résultats de Bidart vers [arrivee], demain à [heure].
  Future<RechercheTrajetsViewModel> afficher(
    WidgetTester tester,
    List<Future<PageRecherche> Function()> reponses, {
    Adresse depart = bidart,
    Adresse arrivee = montaury,
    Heure heure = (heure: 8, minute: 0),
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final vm = RechercheTrajetsViewModel(FauxTrajetService(reponses))
      ..choisirDepart(depart)
      ..choisirArrivee(arrivee)
      ..choisirDate(demain)
      ..choisirHeure(heure);
    await vm.rechercher();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ChangeNotifierProvider.value(
          value: vm,
          child: const RechercheTrajetsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return vm;
  }

  testWidgets(
    'résultats vers un campus : arrivée en avant, conducteur, places',
    (tester) async {
      final semantique = tester.ensureSemantics();
      await afficher(tester, [
        () async =>
            PageRecherche(trajets: [trajetDeLucas()], derniere: true, total: 1),
      ]);

      expect(
        find.bySemanticsLabel(RegExp('De Bidart à Campus Montaury')),
        findsOneWidget,
      );
      expect(find.text('Demain • 1 passager'), findsOneWidget);
      expect(find.text('1 trajet disponible'), findsOneWidget);
      expect(find.text('Arrivée 07:55'), findsOneWidget);
      expect(find.text('départ 07:30 (25 min)'), findsOneWidget);
      expect(find.text('Lucas'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('places dispo.'), findsOneWidget);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantique.dispose();
    },
  );

  testWidgets('depuis un campus : heures de départ et d’arrivée', (
    tester,
  ) async {
    await afficher(
      tester,
      [
        () async => PageRecherche(
          trajets: [
            TrajetTrouve(
              idTrajet: 8,
              villeDepart: 'Anglet',
              campusDepart: 'Montaury',
              villeArrivee: 'Bidart',
              dateHeureDepart: demain.add(
                const Duration(hours: 17, minutes: 30),
              ),
              dateHeureArrivee: demain.add(
                const Duration(hours: 17, minutes: 50),
              ),
              placesLibres: 1,
            ),
          ],
          derniere: true,
          total: 1,
        ),
      ],
      depart: montaury,
      arrivee: bidart,
      heure: (heure: 17, minute: 15),
    );

    expect(find.text('17:30'), findsOneWidget);
    expect(find.text('17:50'), findsOneWidget);
    expect(find.text('(20 min)'), findsOneWidget);
    expect(find.text('place dispo.'), findsOneWidget);
    expect(find.textContaining('Arrivée'), findsNothing);
  });

  testWidgets(
    'non connecté : pas de conducteur, toucher ouvre l’invitation (A3)',
    (tester) async {
      await afficher(tester, [
        () async => PageRecherche(
          trajets: [trajetDeLucas(connecte: false)],
          derniere: true,
          total: 1,
        ),
      ]);

      expect(find.text('Lucas'), findsNothing);
      expect(
        find.text('Connectez-vous pour voir le conducteur'),
        findsOneWidget,
      );

      await tester.tap(find.text('Arrivée 07:55'));
      await tester.pumpAndSettle();
      expect(find.text('Connectez-vous pour voir ce trajet'), findsOneWidget);

      await tester.tap(find.text('Plus tard'));
      await tester.pumpAndSettle();
      expect(find.text('Connectez-vous pour voir ce trajet'), findsNothing);
    },
  );

  testWidgets('liste vide : message A1 et « Modifier ma recherche »', (
    tester,
  ) async {
    await afficher(tester, [
      () async => const PageRecherche(trajets: [], derniere: true, total: 0),
    ]);

    expect(find.text('Aucun trajet disponible'), findsOneWidget);
    expect(
      find.text('Aucun trajet ne correspond à votre recherche'),
      findsOneWidget,
    );
    expect(
      find.textContaining('entre Bidart et Campus Montaury'),
      findsOneWidget,
    );
    expect(find.text('Modifier ma recherche'), findsOneWidget);
    expect(find.byType(CarteTrajetTrouve), findsNothing);
  });

  testWidgets('erreur puis « Réessayer »', (tester) async {
    await afficher(tester, [
      () async => throw ApiException(503, 'Service indisponible.'),
      () async =>
          PageRecherche(trajets: [trajetDeLucas()], derniere: true, total: 1),
    ]);
    expect(find.text('Service indisponible.'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(find.text('Arrivée 07:55'), findsOneWidget);
  });
}
