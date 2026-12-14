import 'package:go_router/go_router.dart';

import '../screens/connexion/connexion_screen.dart';
import '../screens/home_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/splash_screen.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/onboarding_view_model.dart';

/// Chemins de l'application.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const home = '/';

  /// Présentation du service (US01), accessible connecté ou non.
  static const onboarding = '/onboarding';

  /// Routes accessibles sans être connecté.
  /// Toute route absente de cette liste est réservée aux membres connectés.
  static const publiques = {login, onboarding};

  /// Accueil correspondant au rôle du membre connecté.
  /// Un seul accueil existe pour l'instant : ceux des administrateurs
  /// seront à ajouter ici.
  static String accueilPour(String? role) => home;
}

/// Crée le router ; [onboarding] doit déjà être initialisé.
GoRouter createRouter(AuthViewModel auth, OnboardingViewModel onboarding) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    // Réévalue la redirection à chaque changement d'état (connexion, 401...).
    refreshListenable: auth,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final surSplash = location == AppRoutes.splash;

      return switch (auth.status) {
        // Session en cours de vérification : on attend sur le splash.
        AuthStatus.inconnu => surSplash ? null : AppRoutes.splash,
        // Non connecté : route privée (ou splash) -> présentation au premier
        // lancement, connexion ensuite.
        AuthStatus.deconnecte =>
          AppRoutes.publiques.contains(location)
              ? null
              : onboarding.doitAfficher
              ? AppRoutes.onboarding
              : AppRoutes.login,
        // Connecté : inutile de rester sur la connexion ou le splash.
        AuthStatus.connecte =>
          surSplash || location == AppRoutes.login
              ? AppRoutes.accueilPour(auth.utilisateur?.role)
              : null,
      };
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const ConnexionScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
    ],
  );
}
