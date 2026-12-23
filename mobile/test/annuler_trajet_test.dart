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
                child: const AnnulerTrajetScreen(),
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

  FilledButton boutonAnnuler(WidgetTester tester) => tester.widget(
    find.widgetWithText(FilledButton, 'Annuler le trajet'),
  );

  testWidgets('raison, confirmation puis Mes trajets (maquettes 38 à 40)', (
    tester,
  ) async {
    final service = await afficher(tester);

    // pas de raison : bouton desactive
    expect(boutonAnnuler(tester).onPressed, isNull);

    await tester.tap(find.text('Voiture en panne'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Annuler le trajet'));
    await tester.pumpAndSettle();

    expect(find.text('Annuler ce trajet ?'), findsOneWidget);
    expect(find.textContaining('Raison : Voiture en panne'), findsOneWidget);

    await tester.tap(find.text('Oui, annuler'));
    await tester.pumpAndSettle();

    expect(service.annulations, [(1, 'Voiture en panne')]);
    expect(find.text('mes trajets 1'), findsOneWidget);
  });

  testWidgets('renoncer dans la confirmation ne change rien (A1)', (
    tester,
  ) async {
    final service = await afficher(tester);

    await tester.tap(find.text('Imprévu personnel'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Annuler le trajet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Non'));
    await tester.pumpAndSettle();

    expect(service.annulations, isEmpty);
    expect(find.text('Pourquoi annulez-vous ce trajet ?'), findsOneWidget);
  });

  testWidgets('« Garder mon trajet » revient au détail (A1)', (tester) async {
    final service = await afficher(tester);

    await tester.tap(find.text('Garder mon trajet'));
    await tester.pumpAndSettle();

    expect(service.annulations, isEmpty);
    expect(find.text('detail'), findsOneWidget);
  });

  testWidgets('« Autre raison » demande de préciser', (tester) async {
    final service = await afficher(tester);

    await tester.tap(find.text('Autre raison'));
    await tester.pump();
    expect(boutonAnnuler(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '  Grève des bus  ');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Annuler le trajet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oui, annuler'));
    await tester.pumpAndSettle();

    expect(service.annulations, [(1, 'Grève des bus')]);
  });

  testWidgets('trajet déjà parti (409) : message, on reste sur l\'écran', (
    tester,
  ) async {
    final service = await afficher(
      tester,
      erreur: ApiException(
        409,
        'Ce trajet est déjà parti, il ne peut plus être annulé.',
      ),
    );

    await tester.tap(find.text('Voiture en panne'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Annuler le trajet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oui, annuler'));
    await tester.pumpAndSettle();

    expect(service.annulations, hasLength(1));
    expect(
      find.text('Ce trajet est déjà parti, il ne peut plus être annulé.'),
      findsOneWidget,
    );
    expect(find.text('Pourquoi annulez-vous ce trajet ?'), findsOneWidget);
  });
}
