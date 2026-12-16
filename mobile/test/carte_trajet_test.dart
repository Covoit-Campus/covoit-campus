import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/widgets/carte_trajet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

const bayonne = LatLng(43.493, -1.475);
const anglet = LatLng(43.483, -1.559);
const pointsRdv = [LatLng(43.45, -1.5), LatLng(43.47, -1.53)];
const trace = [bayonne, LatLng(43.45, -1.5), LatLng(43.47, -1.53), anglet];

void main() {
  Future<void> afficher(
    WidgetTester tester, {
    List<LatLng> points = pointsRdv,
    List<LatLng> traceRoute = trace,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: CarteTrajet(
            depart: bayonne,
            arrivee: anglet,
            pointsRendezVous: points,
            trace: traceRoute,
            // Pas de téléchargement de tuiles pendant les tests.
            avecFondDeCarte: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'affiche tracé, départ, arrivée, points numérotés et attribution',
    (tester) async {
      await afficher(tester);

      expect(find.byType(PolylineLayer), findsOneWidget);
      expect(find.byKey(const Key('marqueur-depart')), findsOneWidget);
      expect(find.byKey(const Key('marqueur-arrivee')), findsOneWidget);
      expect(find.byKey(const Key('marqueur-rdv-1')), findsOneWidget);
      expect(find.byKey(const Key('marqueur-rdv-2')), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    },
  );

  testWidgets('sans tracé ni point de rendez-vous : départ et arrivée seuls', (
    tester,
  ) async {
    await afficher(tester, points: const [], traceRoute: const []);

    expect(find.byType(PolylineLayer), findsNothing);
    expect(find.byKey(const Key('marqueur-depart')), findsOneWidget);
    expect(find.byKey(const Key('marqueur-arrivee')), findsOneWidget);
    expect(find.byKey(const Key('marqueur-rdv-1')), findsNothing);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
  });

  testWidgets('la carte est décrite pour le lecteur d\'écran', (tester) async {
    final semantique = tester.ensureSemantics();
    await afficher(tester);

    expect(
      find.bySemanticsLabel(
        RegExp('Carte du trajet : départ, 2 points de rendez-vous et arrivée'),
      ),
      findsOneWidget,
    );
    semantique.dispose();
  });
}
