import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'router/app_router.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/onboarding_storage.dart';
import 'services/push_service.dart';
import 'services/token_storage.dart';
import 'services/trajet_service.dart';
import 'theme/app_theme.dart';
import 'view_models/auth_view_model.dart';
import 'view_models/onboarding_view_model.dart';
import 'view_models/recherche_trajets_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStorage = TokenStorage();
  final apiClient = ApiClient(tokenStorage: tokenStorage);
  // Notifications push (TS40) : prêt avant la reprise de session.
  final push = PushService();
  await push.demarrer();
  final authViewModel = AuthViewModel(
    AuthService(apiClient, tokenStorage),
    apiClient,
    push: push,
  )..init();

  // Lu avant le premier écran : le router sait tout de suite s'il faut
  // afficher la présentation (premier lancement).
  final onboardingViewModel = OnboardingViewModel(OnboardingStorage());
  await onboardingViewModel.init();

  runApp(
    CovoitCampusApp(
      apiClient: apiClient,
      authViewModel: authViewModel,
      onboardingViewModel: onboardingViewModel,
    ),
  );
}

class CovoitCampusApp extends StatefulWidget {
  const CovoitCampusApp({
    super.key,
    required this.apiClient,
    required this.authViewModel,
    required this.onboardingViewModel,
  });

  final ApiClient apiClient;
  final AuthViewModel authViewModel;
  final OnboardingViewModel onboardingViewModel;

  @override
  State<CovoitCampusApp> createState() => _CovoitCampusAppState();
}

class _CovoitCampusAppState extends State<CovoitCampusApp> {
  // Créé une seule fois (pas à chaque reconstruction).
  late final GoRouter _router = createRouter(
    widget.authViewModel,
    widget.onboardingViewModel,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: widget.apiClient),
        ChangeNotifierProvider<AuthViewModel>.value(
          value: widget.authViewModel,
        ),
        ChangeNotifierProvider<OnboardingViewModel>.value(
          value: widget.onboardingViewModel,
        ),
        // Recherche de trajets (TS32) : critères partagés par l'accueil, les
        // étapes et les résultats.
        ChangeNotifierProvider<RechercheTrajetsViewModel>(
          create: (_) =>
              RechercheTrajetsViewModel(TrajetService(widget.apiClient)),
        ),
      ],
      child: MaterialApp.router(
        title: "Covoit'Campus",
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        // Application en français, quelle que soit la langue du téléphone.
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: _router,
      ),
    );
  }
}
