import 'package:covoit_campus/main.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/auth_service.dart';
import 'package:covoit_campus/services/onboarding_storage.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/view_models/auth_view_model.dart';
import 'package:covoit_campus/view_models/onboarding_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/faux_backend.dart';

/// Titres des 4 écrans d'accueil, dans l'ordre.
const titres = [
  'Fini la galère de parking, partage ton trajet vers le campus.',
  "Pourquoi choisir Covoit'Campus ?",
  'Choisissez votre destination !',
  'Ne perdez plus une minute à chercher une place.',
];

const boutonConnexionDev = 'Se connecter (mode dev)';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  /// Lance l'application comme au démarrage du téléphone (non connecté),
  /// sur un écran de taille téléphone (360 x 800 dp).
  Future<void> lancerApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final tokenStorage = TokenStorage();
    final apiClient = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: fauxBackend(),
    );
    final auth = AuthViewModel(AuthService(apiClient, tokenStorage), apiClient);
    final onboarding = OnboardingViewModel(OnboardingStorage());
    await auth.init();
    await onboarding.init();

    await tester.pumpWidget(
      CovoitCampusApp(
        apiClient: apiClient,
        authViewModel: auth,
        onboardingViewModel: onboarding,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> toucher(WidgetTester tester, String texte) async {
    await tester.ensureVisible(find.text(texte));
    await tester.tap(find.text(texte));
    await tester.pumpAndSettle();
  }

  Future<bool?> onboardingVu() async =>
      (await SharedPreferences.getInstance()).getBool(OnboardingStorage.cle);

  testWidgets(
    'premier lancement : parcours des écrans, modale puis connexion',
    (tester) async {
      await lancerApp(tester);

      // Accueil 1 et 2.
      expect(find.text(titres[0]), findsOneWidget);
      expect(find.text('Gratuit'), findsOneWidget);
      expect(find.text('Passer'), findsOneWidget);
      // « Passer » en haut à droite, pas par-dessus le logo.
      expect(tester.getTopRight(find.text('Passer')).dx, greaterThan(300));
      await toucher(tester, 'Continuer');
      expect(find.text(titres[1]), findsOneWidget);
      expect(find.text('Écologique'), findsOneWidget);
      await toucher(tester, 'Continuer');

      // Accueil 3 : un trajet ouvre la modale, « Plus tard » la referme.
      expect(find.text(titres[2]), findsOneWidget);
      expect(find.text('LM'), findsOneWidget); // avatar à initiales
      await toucher(tester, 'Anglet → Montaury');
      expect(find.text('Connectez-vous pour voir ce trajet'), findsOneWidget);
      await toucher(tester, 'Plus tard');
      expect(find.text('Connectez-vous pour voir ce trajet'), findsNothing);
      expect(find.text(titres[2]), findsOneWidget);
      await toucher(tester, 'Continuer');

      // Accueil 4 : « Continuer » termine la présentation.
      expect(find.text(titres[3]), findsOneWidget);
      expect(find.text('Les règles de la communauté'), findsOneWidget);
      expect(await onboardingVu(), isNull);
      await toucher(tester, 'Continuer');

      expect(find.text(boutonConnexionDev), findsOneWidget);
      expect(await onboardingVu(), isTrue);
    },
  );

  testWidgets('la modale mène à la connexion', (tester) async {
    await lancerApp(tester);
    await toucher(tester, 'Continuer');
    await toucher(tester, 'Continuer');

    await toucher(tester, 'IUT de Bayonne → Biarritz');
    await toucher(tester, 'Se connecter avec mon e-mail universitaire');

    expect(find.text(boutonConnexionDev), findsOneWidget);
    expect(await onboardingVu(), isTrue);
  });

  testWidgets('« Passer » mène directement à la connexion', (tester) async {
    await lancerApp(tester);

    await toucher(tester, 'Passer');

    expect(find.text(boutonConnexionDev), findsOneWidget);
    expect(await onboardingVu(), isTrue);
  });

  testWidgets('balayer change de page et met à jour la pagination', (
    tester,
  ) async {
    await lancerApp(tester);

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text(titres[1]), findsOneWidget);
    expect(find.bySemanticsLabel('Page 2 sur 4'), findsOneWidget);
  });

  testWidgets('2e lancement : la présentation ne s’affiche plus', (
    tester,
  ) async {
    // 1er lancement : présentation affichée puis passée.
    await lancerApp(tester);
    expect(find.text(titres[0]), findsOneWidget);
    await toucher(tester, 'Passer');

    // Fermeture de l'application puis relance (même stockage local).
    await tester.pumpWidget(const SizedBox());
    await lancerApp(tester);

    expect(find.text(titres[0]), findsNothing);
    expect(find.text(boutonConnexionDev), findsOneWidget);
  });

  testWidgets('la présentation reste accessible depuis la connexion', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({OnboardingStorage.cle: true});
    await lancerApp(tester);

    await toucher(tester, 'Découvrir le service');

    expect(find.text(titres[0]), findsOneWidget);
  });

  testWidgets('accessibilité : zones cliquables, libellés et contrastes', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await lancerApp(tester);

    Future<void> verifierGuidelines() async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }

    for (var page = 0; page < titres.length; page++) {
      await verifierGuidelines();
      if (page == 2) {
        // Modale de connexion requise, ouverte depuis l'accueil 3.
        await toucher(tester, 'Anglet → Montaury');
        await verifierGuidelines();
        await toucher(tester, 'Plus tard');
      }
      if (page < titres.length - 1) await toucher(tester, 'Continuer');
    }

    semantics.dispose();
  });
}
