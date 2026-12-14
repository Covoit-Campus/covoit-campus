import 'package:covoit_campus/models/profil.dart';
import 'package:covoit_campus/screens/modifier_profil_screen.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/profil_service.dart';
import 'package:covoit_campus/theme/app_theme.dart';
import 'package:covoit_campus/view_models/modifier_profil_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

const sarah = Profil(
  id: 1,
  nom: 'Legrand',
  prenom: 'Sarah',
  emailUniversitaire: 'sarah.legrand@univ-pau.fr',
  typeMembre: 'étudiant',
  universite: 'UPPA',
  telephone: '06 12 34 56 78',
);

/// Faux service : réussit, ou lève l'erreur 422 prévue.
class FauxProfilService implements ProfilService {
  FauxProfilService({this.erreurServeur});

  final ValidationException? erreurServeur;
  int appels = 0;

  @override
  Future<Profil> modifier({
    required String? genre,
    required String? telephone,
    required String? description,
    List<int>? photoOctets,
    String? photoNom,
  }) async {
    appels++;
    if (erreurServeur != null) throw erreurServeur!;
    return const Profil(
      id: 1,
      nom: 'Legrand',
      prenom: 'Sarah',
      emailUniversitaire: 'sarah.legrand@univ-pau.fr',
      typeMembre: 'étudiant',
      telephone: '07 00 00 00 00',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Profil? resultat;

  /// Ouvre l'écran par-dessus une page, comme depuis le Profil.
  Future<void> ouvrir(WidgetTester tester, FauxProfilService service) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    resultat = null;

    final vm = ModifierProfilViewModel(service, sarah);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  resultat = await Navigator.of(context).push<Profil>(
                    MaterialPageRoute(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: vm,
                        child: const ModifierProfilScreen(),
                      ),
                    ),
                  );
                },
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
  }

  Future<void> toucher(WidgetTester tester, String texte) async {
    await tester.ensureVisible(find.text(texte));
    await tester.pumpAndSettle();
    await tester.tap(find.text(texte));
    await tester.pumpAndSettle();
  }

  testWidgets('pré-rempli, infos Keycloak en lecture seule', (tester) async {
    await ouvrir(tester, FauxProfilService());

    expect(find.text('Legrand'), findsOneWidget);
    expect(find.text('sarah.legrand@univ-pau.fr'), findsOneWidget);
    expect(find.text('06 12 34 56 78'), findsOneWidget);
    expect(
      find.textContaining('Information gérée par Keycloak'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.lock_outline), findsNWidgets(4));
  });

  testWidgets('erreur de saisie affichée sous le champ téléphone', (
    tester,
  ) async {
    final service = FauxProfilService();
    await ouvrir(tester, service);

    await tester.enterText(find.byKey(const Key('champ-telephone')), '123');
    await toucher(tester, 'Enregistrer les modifications');

    expect(find.text(ReglesProfil.messageTelephone), findsOneWidget);
    expect(service.appels, 0);
  });

  testWidgets('erreur 422 du serveur affichée sous le champ', (tester) async {
    await ouvrir(
      tester,
      FauxProfilService(
        erreurServeur: ValidationException('Donnees invalides.', {
          'telephone': 'Ce numero est refuse par le serveur.',
        }),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('champ-telephone')),
      '0612345678',
    );
    await toucher(tester, 'Enregistrer les modifications');

    expect(find.text('Ce numero est refuse par le serveur.'), findsOneWidget);
  });

  testWidgets('Enregistrer : retour avec le profil mis à jour', (tester) async {
    await ouvrir(tester, FauxProfilService());

    await tester.enterText(
      find.byKey(const Key('champ-telephone')),
      '0700000000',
    );
    await toucher(tester, 'Enregistrer les modifications');

    expect(find.text('ouvrir'), findsOneWidget);
    expect(resultat?.telephone, '07 00 00 00 00');
  });

  testWidgets('Annuler avec modifications demande confirmation (A1)', (
    tester,
  ) async {
    await ouvrir(tester, FauxProfilService());

    await tester.enterText(
      find.byKey(const Key('champ-description')),
      'Bonjour',
    );
    await toucher(tester, 'Annuler');
    expect(find.text('Abandonner les modifications ?'), findsOneWidget);

    await tester.tap(find.text('Abandonner'));
    await tester.pumpAndSettle();
    expect(find.text('ouvrir'), findsOneWidget);
    expect(resultat, isNull);
  });
}
