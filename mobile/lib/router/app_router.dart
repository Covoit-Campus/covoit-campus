import 'package:go_router/go_router.dart';

import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/splash_screen.dart';
import '../view_models/auth_view_model.dart';

/// Chemins de l'application.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const home = '/';

  /// Routes accessibles sans être connecté.
  /// Toute route absente de cette liste est réservée aux membres connectés.
  static const publiques = {login};
}

GoRouter createRouter(AuthViewModel auth) {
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
        // Non connecté : route privée (ou splash) -> connexion.
        AuthStatus.deconnecte =>
          AppRoutes.publiques.contains(location) ? null : AppRoutes.login,
        // Connecté : inutile de rester sur la connexion ou le splash.
        AuthStatus.connecte =>
          surSplash || location == AppRoutes.login ? AppRoutes.home : null,
      };
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
    ],
  );
}
