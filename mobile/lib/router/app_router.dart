import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/ma_reservation.dart';
import '../models/profil.dart';
import '../models/trajet_detail.dart';
import '../models/utilisateur.dart';
import '../models/mon_trajet.dart';
import '../screens/a_venir_screen.dart';
import '../screens/annuler_trajet_screen.dart';
import '../screens/admin/admin_accueil_screen.dart';
import '../screens/admin/admin_etablissement_accueil_screen.dart';
import '../screens/ajouter_vehicule_screen.dart';
import '../screens/connexion/connexion_screen.dart';
import '../screens/detail_trajet_screen.dart';
import '../screens/devenir_conducteur_screen.dart';
import '../screens/home_screen.dart';
import '../screens/itineraire_trajet_screen.dart';
import '../screens/mes_trajets_screen.dart';
import '../screens/passagers_screen.dart';
import '../screens/modifier_profil_screen.dart';
import '../screens/modifier_trajet_screen.dart';
import '../screens/navigation_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/parametres_screen.dart';
import '../screens/profil_screen.dart';
import '../screens/publier_trajet_screen.dart';
import '../screens/recherche_trajets_screen.dart';
import '../screens/reserver_trajet_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/supprimer_compte_screen.dart';
import '../screens/vehicule_screen.dart';
import '../services/api_client.dart';
import '../services/itineraire_service.dart';
import '../services/notification_service.dart';
import '../services/profil_service.dart';
import '../services/reservation_service.dart';
import '../services/trajet_service.dart';
import '../services/vehicule_service.dart';
import '../view_models/ajouter_vehicule_view_model.dart';
import '../view_models/annuler_trajet_view_model.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/detail_trajet_view_model.dart';
import '../view_models/itineraire_trajet_view_model.dart';
import '../view_models/mes_reservations_view_model.dart';
import '../view_models/mes_trajets_view_model.dart';
import '../view_models/notifications_view_model.dart';
import '../view_models/passagers_view_model.dart';
import '../view_models/modifier_profil_view_model.dart';
import '../view_models/modifier_trajet_view_model.dart';
import '../view_models/onboarding_view_model.dart';
import '../view_models/profil_view_model.dart';
import '../view_models/publier_trajet_view_model.dart';
import '../view_models/reserver_trajet_view_model.dart';
import '../view_models/vehicule_view_model.dart';

/// Chemins de l'application.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const home = '/';

  /// Onglets de la barre de navigation, avec [home] et [profil].
  static const publier = '/publier';
  static const trajets = '/trajets';

  /// Recherche de trajets (TS32) : étapes puis résultats, connecté ou non.
  static const recherche = '/recherche';

  /// Mes trajets juste après une publication (TS24) : la liste est
  /// rechargée et un message confirme la publication.
  static String trajetsApresPublication(int idTrajet) =>
      '$trajets?publie=$idTrajet';

  /// Mes trajets juste après une annulation (TS30, maquettes 39 et 40).
  static String trajetsApresAnnulation(int idTrajet) =>
      '$trajets?annule=$idTrajet';

  /// Mes trajets juste après une demande de réservation (TS42) : onglet
  /// « Passager ».
  static String trajetsApresReservation(int idReservation) =>
      '$trajets?reserve=$idReservation';

  /// Détail d'un trajet (US15, TS34), ouvert depuis « Mes trajets ».
  static const trajet = '/trajets/:id';
  static String trajetDe(int id) => '/trajets/$id';

  /// Passagers acceptés d'un trajet, pour son conducteur (TS38, maquette 121).
  static const passagers = '/trajets/:id/passagers';
  static String passagersDe(int id) => '/trajets/$id/passagers';

  /// Écrans ouverts depuis le détail d'un trajet, sous-routes de [trajet].
  static const itineraire = 'itineraire'; // TS36
  static String itineraireDe(int id) => '/trajets/$id/$itineraire';
  static const modifierTrajet = 'modifier'; // TS28
  static String modifierTrajetDe(int id) => '/trajets/$id/$modifierTrajet';
  static const annulerTrajet = 'annuler'; // TS30
  static String annulerTrajetDe(int id) => '/trajets/$id/$annulerTrajet';
  static const reserver = 'reserver'; // TS42
  static String reserverDe(int id) => '/trajets/$id/$reserver';
  static const demandes = 'demandes'; // Sprint 3
  static String demandesDe(int id) => '/trajets/$id/$demandes';
  static const messages = '/messages';

  /// Détail d'une réservation (US17, TS52), ouvert depuis l'onglet
  /// « Passager » de Mes trajets ; la réservation est passée par « extra ».
  static const reservation = '/reservations/:id';
  static String reservationDe(int id) => '/reservations/$id';

  /// Annulation d'une réservation (US18, TS50), sous-route de [reservation].
  static const annulerReservation = 'annuler';
  static String annulerReservationDe(int id) =>
      '/reservations/$id/$annulerReservation';

  /// Présentation du service (US01), accessible connecté ou non.
  static const onboarding = '/onboarding';

  /// Profil du membre connecté (TS13).
  static const profil = '/profil';

  /// Écrans des autres TS, ouverts depuis le profil.
  static const modifierProfil = '/profil/modifier'; // TS15
  static const devenirConducteur = '/devenir-conducteur'; // TS17
  static const ajouterVehicule = '$devenirConducteur/vehicule';
  static const vehicule = '/vehicules/:plaque'; // TS19
  static String vehiculeDe(String plaque) =>
      '/vehicules/${Uri.encodeComponent(plaque)}';
  static const avis = '/profil/avis';
  static const preferences = '/profil/preferences';
  static const parametres = '/parametres'; // TS11
  static const confidentialite = '$parametres/confidentialite';
  static const supprimerCompte = '$parametres/supprimer-compte';
  static const aide = '/aide';
  static const notifications = '/notifications';

  /// Espace de l'administrateur d'établissement (maquette 89).
  static const adminEtablissement = '/admin-etablissement';
  static const adminUniversite = '$adminEtablissement/universite';
  static const adminModifierUniversite = '$adminUniversite/modifier';
  static const adminEtablissementAnalytique = '$adminEtablissement/analytique';

  /// Espace de l'administrateur de l'application (maquette 96).
  static const adminApp = '/admin';
  static const adminUtilisateurs = '$adminApp/utilisateurs';
  static const adminUniversites = '$adminApp/universites';
  static const adminSignalements = '$adminApp/signalements';
  static const adminAnalytique = '$adminApp/analytique';

  /// Routes accessibles sans être connecté.
  /// Toute route absente de cette liste est réservée aux membres connectés.
  static const publiques = {login, onboarding, recherche};

  /// Accueil correspondant au rôle du membre connecté.
  static String accueilPour(String? role) => switch (role) {
    Utilisateur.roleAdminEtablissement => adminEtablissement,
    Utilisateur.roleAdminApp => adminApp,
    _ => home,
  };

  /// Vrai si [role] peut ouvrir [location]. Chaque accueil, et les pages
  /// d'administration qui en dépendent, sont réservés à leur rôle.
  /// Ce contrôle ne protège que l'affichage : l'API vérifie aussi les droits.
  static bool autorisee(String location, String? role) {
    for (final accueil in const [adminEtablissement, adminApp]) {
      if (location == accueil || location.startsWith('$accueil/')) {
        return accueilPour(role) == accueil;
      }
    }
    return location != home || accueilPour(role) == home;
  }
}

/// Crée le router ; [onboarding] doit déjà être initialisé.
GoRouter createRouter(AuthViewModel auth, OnboardingViewModel onboarding) {
  GoRoute aVenir(String path, String titre, String tache) => GoRoute(
    path: path,
    builder: (context, state) => AVenirScreen(titre: titre, tache: tache),
  );

  StatefulShellBranch onglet(GoRoute route, [GoRoute? autre]) =>
      StatefulShellBranch(routes: [route, ?autre]);

  // change a chaque demande de reservation envoyee (TS42)
  final nouvelleDemande = ValueNotifier(0);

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
        // lancement ou après une déconnexion (bandeau), connexion ensuite.
        AuthStatus.deconnecte =>
          AppRoutes.publiques.contains(location)
              ? null
              : onboarding.doitAfficher || auth.messageDeconnexion != null
              ? AppRoutes.onboarding
              : AppRoutes.login,
        // Connecté : inutile de rester sur la connexion ou le splash, et
        // chaque rôle a son propre accueil.
        AuthStatus.connecte =>
          surSplash ||
                  location == AppRoutes.login ||
                  !AppRoutes.autorisee(location, auth.utilisateur?.role)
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
      // Écrans avec la barre d'onglets. Chaque onglet garde son état quand
      // on en change. L'ordre est celui de NavigationScreen.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => NavigationScreen(shell: shell),
        branches: [
          onglet(
            GoRoute(
              path: AppRoutes.home,
              builder: (context, state) => const HomeScreen(),
            ),
          ),
          onglet(
            // Publier un trajet (TS24) : véhicules chargés à l'ouverture.
            GoRoute(
              path: AppRoutes.publier,
              builder: (context, state) {
                final client = context.read<ApiClient>();
                return ChangeNotifierProvider(
                  create: (context) => PublierTrajetViewModel(
                    profils: ProfilService(client),
                    itineraires: ItineraireService(client),
                    trajets: TrajetService(client),
                  )..charger(),
                  child: const PublierTrajetScreen(),
                );
              },
            ),
          ),
          onglet(
            // Mes trajets (TS26) : la liste est chargée à l'ouverture, et
            // rechargée après chaque publication (adresse différente).
            GoRoute(
              path: AppRoutes.trajets,
              builder: (context, state) => MultiProvider(
                key: ValueKey(state.uri.toString()),
                providers: [
                  ChangeNotifierProvider(
                    create: (context) => MesTrajetsViewModel(
                      TrajetService(context.read<ApiClient>()),
                    )..charger(),
                  ),
                  // onglet Passager (TS52) : charge a la premiere ouverture
                  ChangeNotifierProvider(
                    create: (context) => MesReservationsViewModel(
                      ReservationService(context.read<ApiClient>()),
                      nouvelleDemande: nouvelleDemande,
                    )..charger(),
                  ),
                ],
                child: MesTrajetsScreen(
                  vientDePublier: state.uri.queryParameters.containsKey(
                    'publie',
                  ),
                  vientDAnnuler: state.uri.queryParameters.containsKey(
                    'annule',
                  ),
                  vientDeReserver: state.uri.queryParameters.containsKey(
                    'reserve',
                  ),
                ),
              ),
            ),
          ),
          onglet(aVenir(AppRoutes.messages, 'Messages', 'à planifier')),
          onglet(
            // Le ViewModel est créé à l'ouverture de l'écran et charge /me.
            GoRoute(
              path: AppRoutes.profil,
              builder: (context, state) => ChangeNotifierProvider(
                create: (context) =>
                    ProfilViewModel(ProfilService(context.read<ApiClient>()))
                      ..charger(),
                child: const ProfilScreen(),
              ),
            ),
            // Paramètres (TS11) : garde la barre d'onglets, comme la maquette.
            GoRoute(
              path: AppRoutes.parametres,
              builder: (context, state) => const ParametresScreen(),
            ),
          ),
        ],
      ),
      // Recherche de trajets (TS32), publique : le view model est partagé
      // par toute l'appli (main.dart), pour garder les critères de l'accueil.
      GoRoute(
        path: AppRoutes.recherche,
        builder: (context, state) => const RechercheTrajetsScreen(),
      ),
      // Formulaire de modification (TS15). Le profil à modifier est passé
      // par « extra » depuis l'écran Profil ; sans lui, retour au profil.
      GoRoute(
        path: AppRoutes.modifierProfil,
        redirect: (context, state) =>
            state.extra is Profil ? null : AppRoutes.profil,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => ModifierProfilViewModel(
            ProfilService(context.read<ApiClient>()),
            state.extra! as Profil,
          ),
          child: const ModifierProfilScreen(),
        ),
      ),
      // Devenir conducteur (TS17). Les deux écrans renvoient la plaque du
      // véhicule ajouté, ou null si l'utilisateur renonce.
      GoRoute(
        path: AppRoutes.devenirConducteur,
        builder: (context, state) => const DevenirConducteurScreen(),
      ),
      GoRoute(
        path: AppRoutes.ajouterVehicule,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => AjouterVehiculeViewModel(
            VehiculeService(context.read<ApiClient>()),
          ),
          child: const AjouterVehiculeScreen(),
        ),
      ),
      // Fiche véhicule (TS19), chargée à l'ouverture depuis sa plaque.
      // « extra » vaut true juste après l'ajout du véhicule (TS17).
      GoRoute(
        path: AppRoutes.vehicule,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => VehiculeViewModel(
            VehiculeService(context.read<ApiClient>()),
            state.pathParameters['plaque']!,
          )..charger(),
          child: VehiculeScreen(vientDEtreAjoute: state.extra == true),
        ),
      ),
      // Passagers d'un trajet (TS38), avant le detail pour que
      // /trajets/{id}/passagers ouvre bien cet ecran.
      GoRoute(
        path: AppRoutes.passagers,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => PassagersViewModel(
            TrajetService(context.read<ApiClient>()),
            int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
          )..charger(),
          child: PassagersScreen(
            trajet: switch (state.extra) {
              MonTrajet t => t,
              _ => null,
            },
          ),
        ),
      ),
      // Détail d'un trajet (TS34), chargé à l'ouverture depuis son numéro.
      // Ses boutons ouvrent les écrans des autres US, « à venir » en attendant.
      GoRoute(
        path: AppRoutes.trajet,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => DetailTrajetViewModel(
            TrajetService(context.read<ApiClient>()),
            // numero invalide : l'api repond 404 et l'ecran le dit (A1)
            int.tryParse(state.pathParameters['id']!) ?? 0,
          )..charger(),
          child: const DetailTrajetScreen(),
        ),
        routes: [
          // itineraire sur la carte (TS36), charge a l'ouverture
          GoRoute(
            path: AppRoutes.itineraire,
            builder: (context, state) => ChangeNotifierProvider(
              create: (context) => ItineraireTrajetViewModel(
                TrajetService(context.read<ApiClient>()),
                int.tryParse(state.pathParameters['id']!) ?? 0,
              )..charger(),
              child: const ItineraireTrajetScreen(),
            ),
          ),
          // Formulaire de modification (TS28). Le trajet est passé par
          // « extra » depuis le détail ; sans lui, retour au détail.
          GoRoute(
            path: AppRoutes.modifierTrajet,
            redirect: (context, state) => state.extra is TrajetDetail
                ? null
                : '/trajets/${state.pathParameters['id']}',
            builder: (context, state) => ChangeNotifierProvider(
              create: (context) {
                final client = context.read<ApiClient>();
                return ModifierTrajetViewModel(
                  TrajetService(client),
                  ProfilService(client),
                  ItineraireService(client),
                  state.extra! as TrajetDetail,
                )..chargerVehicules();
              },
              child: const ModifierTrajetScreen(),
            ),
          ),
          // raison puis confirmation (TS30, maquette 38)
          GoRoute(
            path: AppRoutes.annulerTrajet,
            builder: (context, state) => ChangeNotifierProvider(
              create: (context) => AnnulerTrajetViewModel(
                TrajetService(context.read<ApiClient>()),
                int.tryParse(state.pathParameters['id']!) ?? 0,
              ),
              // resume du trajet passe par le detail (absent : pas de resume)
              child: AnnulerTrajetScreen(
                trajet: state.extra is TrajetDetail
                    ? state.extra! as TrajetDetail
                    : null,
              ),
            ),
          ),
          // Demande de réservation (TS42). Le trajet est passé par « extra »
          // depuis le détail ; sans lui, retour au détail.
          GoRoute(
            path: AppRoutes.reserver,
            redirect: (context, state) => state.extra is TrajetDetail
                ? null
                : '/trajets/${state.pathParameters['id']}',
            builder: (context, state) => ChangeNotifierProvider(
              create: (context) {
                final client = context.read<ApiClient>();
                return ReserverTrajetViewModel(
                  ReservationService(client),
                  TrajetService(client),
                  state.extra! as TrajetDetail,
                  onReserve: () => nouvelleDemande.value++,
                );
              },
              child: const ReserverTrajetScreen(),
            ),
          ),
          aVenir(AppRoutes.demandes, 'Demandes de réservation', 'Sprint 3'),
        ],
      ),
      // Détail d'une réservation (TS52) : le détail du trajet vu par le
      // passager. Sans la réservation passée par la liste (lien direct),
      // retour à Mes trajets.
      GoRoute(
        path: AppRoutes.reservation,
        redirect: (context, state) =>
            state.extra is MaReservation ? null : AppRoutes.trajets,
        builder: (context, state) {
          final reservation = state.extra! as MaReservation;
          return ChangeNotifierProvider(
            create: (context) => DetailTrajetViewModel(
              TrajetService(context.read<ApiClient>()),
              reservation.trajet.idTrajet,
            )..charger(),
            child: DetailTrajetScreen(reservation: reservation),
          );
        },
        routes: [
          aVenir(
            AppRoutes.annulerReservation,
            'Annuler la réservation',
            'TS50',
          ),
        ],
      ),
      aVenir(AppRoutes.avis, 'Mes avis', 'à planifier'),
      aVenir(AppRoutes.preferences, 'Préférences de voyage', 'à planifier'),
      aVenir(
        AppRoutes.confidentialite,
        'Confidentialité & sécurité',
        'à planifier',
      ),
      GoRoute(
        path: AppRoutes.supprimerCompte,
        builder: (context, state) => const SupprimerCompteScreen(),
      ),
      aVenir(AppRoutes.aide, 'Aide & Support', 'à planifier'),
      // ecran Notifications ouvert par la cloche de l'accueil (TS40)
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => NotificationsViewModel(
            NotificationService(context.read<ApiClient>()),
          )..charger(),
          child: const NotificationsScreen(),
        ),
      ),
      // Administrateur d'établissement : /me donne le nom de son université.
      GoRoute(
        path: AppRoutes.adminEtablissement,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) =>
              ProfilViewModel(ProfilService(context.read<ApiClient>()))
                ..charger(),
          child: const AdminEtablissementAccueilScreen(),
        ),
      ),
      aVenir(
        AppRoutes.adminUniversite,
        "Informations de l'université",
        'à planifier',
      ),
      aVenir(
        AppRoutes.adminModifierUniversite,
        "Modifier l'université",
        'à planifier',
      ),
      aVenir(
        AppRoutes.adminEtablissementAnalytique,
        'Module analytique',
        'à planifier',
      ),
      GoRoute(
        path: AppRoutes.adminApp,
        builder: (context, state) => const AdminAccueilScreen(),
      ),
      aVenir(AppRoutes.adminUtilisateurs, 'Utilisateurs', 'à planifier'),
      aVenir(AppRoutes.adminUniversites, 'Universités', 'à planifier'),
      aVenir(AppRoutes.adminSignalements, 'Signalements', 'à planifier'),
      aVenir(AppRoutes.adminAnalytique, 'Module analytique', 'à planifier'),
    ],
  );
}
