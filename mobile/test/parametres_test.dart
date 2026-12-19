import 'package:covoit_campus/main.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/auth_service.dart';
import 'package:covoit_campus/services/onboarding_storage.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:covoit_campus/theme/app_colors.dart';
import 'package:covoit_campus/theme/app_messages.dart';
import 'package:covoit_campus/view_models/auth_view_model.dart';
import 'package:covoit_campus/view_models/onboarding_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/faux_backend.dart';

/// Écran Paramètres et déconnexion (TS11).
void main() {
  late List<http.Request> requetes;
  late bool sessionExpiree;
  late ApiClient client;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({OnboardingStorage.cle: true});
    requetes = [];
    sessionExpiree = false;
  });

  Future<void> toucher(WidgetTester tester, Finder cible) async {
    await tester.tap(cible);
    await tester.pumpAndSettle();
  }

  /// Ouvre l'application connectée, sur l'écran Paramètres.
  Future<void> ouvrirParametres(WidgetTester tester) async {
    // Taille d'un petit téléphone (360 x 800).
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final tokenStorage = TokenStorage();
    await tokenStorage.save('abc');
    client = ApiClient(
      tokenStorage: tokenStorage,
      httpClient: fauxBackend(
        requetes: requetes,
        sessionExpiree: () => sessionExpiree,
      ),
    );
    final auth = AuthViewModel(AuthService(client, tokenStorage), client);
    final onboarding = OnboardingViewModel(OnboardingStorage());
    await auth.init();
    await onboarding.init();
    await tester.pumpWidget(
      CovoitCampusApp(
        apiClient: client,
        authViewModel: auth,
        onboardingViewModel: onboarding,
      ),
    );
    await tester.pumpAndSettle();
    await toucher(tester, find.text('Profil'));
    await toucher(tester, find.text('Paramètres'));
  }

  Future<void> verifierAccessibilite(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }

  final boutonDeconnexion = find.widgetWithText(FilledButton, 'Se déconnecter');
  final barre = find.byType(BottomNavigationBar);

  bool deconnexionEnvoyee() =>
      requetes.any((r) => r.url.path == '/api/v1/auth/logout');

  testWidgets('entrées des Paramètres, déconnexion en rouge', (tester) async {
    await ouvrirParametres(tester);

    expect(barre, findsOneWidget);
    expect(find.text('MON COMPTE'), findsOneWidget);
    expect(find.text('SÉCURITÉ & INFOS'), findsOneWidget);
    const entrees = [
      'Notifications',
      'Confidentialité & sécurité',
      'Suppression du compte',
    ];
    expect(find.byType(ListTile), findsNWidgets(entrees.length));
    expect(
      tester
          .widget<FilledButton>(boutonDeconnexion)
          .style
          ?.backgroundColor
          ?.resolve({}),
      AppColors.error,
    );
    await verifierAccessibilite(tester);

    // Chaque entrée ouvre sa page.
    for (final entree in entrees) {
      await toucher(tester, find.text(entree));
      expect(barre, findsNothing);
      await toucher(tester, find.byType(BackButton));
      expect(find.text('MON COMPTE'), findsOneWidget);
    }
  });

  testWidgets('suppression du compte : conséquences puis accord explicite', (
    tester,
  ) async {
    await ouvrirParametres(tester);
    await toucher(tester, find.text('Suppression du compte'));

    expect(find.text('Attention : action irréversible'), findsOneWidget);
    expect(find.textContaining('définitivement effacés'), findsOneWidget);
    expect(find.textContaining('seront annulés'), findsOneWidget);
    expect(find.textContaining('véhicule'), findsOneWidget);
    await verifierAccessibilite(tester);

    final supprimer = find.widgetWithText(
      FilledButton,
      'Supprimer définitivement mon compte',
    );
    final conserver = find.text('Conserver mon compte');
    await tester.scrollUntilVisible(conserver, 100);
    expect(tester.widget<FilledButton>(supprimer).enabled, isFalse);

    await toucher(tester, find.byType(Checkbox));
    expect(tester.widget<FilledButton>(supprimer).enabled, isTrue);

    // Pas encore de suppression dans l'API : l'appli ne prétend rien.
    final avant = requetes.length;
    await toucher(tester, supprimer);
    expect(find.textContaining("n'a pas été supprimé"), findsOneWidget);
    expect(requetes.length, avant);
    expect(await TokenStorage().read(), 'abc');

    // Le message, en bas de l'écran, disparaît tout seul.
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await toucher(tester, conserver);
    expect(find.text('MON COMPTE'), findsOneWidget);
  });

  testWidgets("retour au profil : bouton d'Android et onglet", (tester) async {
    await ouvrirParametres(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Mes avis'), findsOneWidget);

    await toucher(tester, find.text('Paramètres'));
    await toucher(tester, find.text('Profil'));
    expect(find.text('Mes avis'), findsOneWidget);
  });

  testWidgets('annuler la déconnexion : rien ne change', (tester) async {
    await ouvrirParametres(tester);
    await toucher(tester, boutonDeconnexion);

    expect(find.text('Se déconnecter ?'), findsOneWidget);
    await verifierAccessibilite(tester);

    await toucher(tester, find.text('Annuler'));
    expect(find.text('Se déconnecter ?'), findsNothing);
    expect(find.text('Paramètres'), findsOneWidget);
    expect(deconnexionEnvoyee(), isFalse);
    expect(await TokenStorage().read(), 'abc');
  });

  testWidgets(
    "confirmer : session fermée, jeton effacé et message d'au revoir",
    (tester) async {
      await ouvrirParametres(tester);
      await toucher(tester, boutonDeconnexion);
      await toucher(tester, boutonDeconnexion.last);

      final envoi = requetes.singleWhere(
        (r) => r.url.path == '/api/v1/auth/logout',
      );
      expect(envoi.method, 'POST');
      expect(envoi.headers['Authorization'], 'Bearer abc');
      expect(envoi.url.toString(), isNot(contains('abc')));
      expect(await TokenStorage().read(), isNull);

      expect(barre, findsNothing);
      expect(find.text(AuthViewModel.messageAuRevoir), findsOneWidget);
      await verifierAccessibilite(tester);

      await toucher(tester, find.text('Passer'));
      expect(find.text('Créer un compte'), findsOneWidget);
      expect(find.text(AuthViewModel.messageAuRevoir), findsNothing);
    },
  );

  testWidgets("session expirée (401) : retour à l'accueil avec un message", (
    tester,
  ) async {
    await ouvrirParametres(tester);

    sessionExpiree = true;
    // N'importe quel appel refusé suffit.
    await expectLater(
      client.get('/v1/me'),
      throwsA(isA<UnauthorizedException>()),
    );
    await tester.pumpAndSettle();

    expect(find.text(AuthViewModel.messageSessionExpiree), findsOneWidget);
    expect(barre, findsNothing);
    expect(await TokenStorage().read(), isNull);

    // le bandeau ne reste pas : il part tout seul apres quelques secondes
    await tester.pump(MessageTemporaire.dureeParDefaut);
    await tester.pumpAndSettle();
    expect(find.text(AuthViewModel.messageSessionExpiree), findsNothing);
    expect(find.text('Passer'), findsOneWidget);
  });
}
