import 'package:covoit_campus/models/trajet_detail.dart';
import 'package:covoit_campus/screens/annuler_trajet_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/trajet_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/annuler_trajet_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'detail_trajet_screen_test.dart' show trajetDemo;

/// Faux service : garde les annulations demandées.
class FauxTrajetService implements TrajetService {
  FauxTrajetService({this.erreur});

  final ApiException? erreur;
  final annulations = <(int, String)>[];

  @override
  Future<TrajetDetail> annuler(int id, String motif) async {
    annulations.add((id, motif));
    if (erreur case final e?) throw e;
    return trajetDemo(statut: TrajetDetail.statutAnnule);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<FauxTrajetService> afficher(
    WidgetTester tester, {
    ApiException? erreur,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final service = FauxTrajetService(erreur: erreur);
    final router = GoRouter(
      initialLocation: '/trajets/1',
      routes: [
        GoRoute(
          path: '/trajets',
          builder: (context, state) =>
              Text('mes trajets ${state.uri.queryParameters['annule']}'),
        ),
        GoRoute(
          path: '/trajets/:id',
          builder: (context, state) => const Text('detail'),
          routes: [
            GoRoute(
              path: 'annuler',
              builder: (context, state) => ChangeNotifierProvider(
                create: (context) => AnnulerTrajetViewModel(service, 1),
                child: AnnulerTrajetScreen(trajet: trajetDemo()),
              ),
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    router.push('/trajets/1/annuler');
    await tester.pumpAndSettle();
    return service;
  }

  final confirmer = find.widgetWithText(FilledButton, "Confirmer l'annulation");

  FilledButton bouton(WidgetTester tester) => tester.widget(confirmer);

  testWidgets('avertissement, résumé et motifs (maquette 38)', (tester) async {
    await afficher(tester);

    expect(find.text('Annuler mon trajet'), findsOneWidget);
    expect(find.textContaining('Cette action est définitive'), findsOneWidget);
    expect(find.text('RÉSUMÉ DU TRAJET'), findsOneWidget);
    expect(find.text('Bidart'), findsOneWidget);
    expect(find.text('Campus Montaury'), findsOneWidget);
    for (final raison in AnnulerTrajetViewModel.raisons) {
      expect(find.text(raison), findsOneWidget);
    }
    expect(
      find.textContaining('passagers seront automatiquement informés'),
      findsOneWidget,
    );
    // pas de motif : bouton desactive
    expect(bouton(tester).onPressed, isNull);
  });

  testWidgets('motif puis confirmation : Mes trajets (maquettes 39 et 40)', (
    tester,
  ) async {
    final service = await afficher(tester);

    await tester.tap(find.text('Voiture plus en état'));
    await tester.pump();
    await tester.tap(confirmer);
    await tester.pumpAndSettle();

    expect(service.annulations, [(1, 'Voiture plus en état')]);
    expect(find.text('mes trajets 1'), findsOneWidget);
  });

  testWidgets('revenir en arrière ne change rien (A1)', (tester) async {
    final service = await afficher(tester);

    await tester.tap(find.text('Changement de plans'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(service.annulations, isEmpty);
    expect(find.text('detail'), findsOneWidget);
  });

  testWidgets('« Autre raison » demande de préciser', (tester) async {
    final service = await afficher(tester);

    await tester.tap(find.text('Autre raison'));
    await tester.pump();
    expect(bouton(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '  Grève des bus  ');
    await tester.pump();
    await tester.tap(confirmer);
    await tester.pumpAndSettle();

    expect(service.annulations, [(1, 'Grève des bus')]);
  });

  testWidgets("trajet déjà parti (409) : message, on reste sur l'écran", (
    tester,
  ) async {
    final service = await afficher(
      tester,
      erreur: ApiException(
        409,
        'Ce trajet est déjà parti, il ne peut plus être annulé.',
      ),
    );

    await tester.tap(find.text('Problème personnel / santé'));
    await tester.pump();
    await tester.tap(confirmer);
    await tester.pumpAndSettle();

    expect(service.annulations, hasLength(1));
    expect(
      find.text('Ce trajet est déjà parti, il ne peut plus être annulé.'),
      findsOneWidget,
    );
    expect(find.text('Annuler mon trajet'), findsOneWidget);
  });
}
