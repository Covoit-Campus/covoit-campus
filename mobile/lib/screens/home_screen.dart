import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_logo.dart';
import '../view_models/auth_view_model.dart';

/// Accueil du membre connecté (maquette « accueil-connecte »).
///
/// La recherche de trajet et « Vos derniers trajets » seront ajoutés avec
/// leurs propres TS.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final prenom = context.watch<AuthViewModel>().utilisateur?.prenom;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.white,
        centerTitle: false,
        // Rétrécit si la police du téléphone est agrandie.
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: AppLogo(taille: 30),
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
          const _MenuCompte(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Semantics(
            header: true,
            child: Text(
              prenom == null ? 'Bonjour 👋' : 'Bonjour, $prenom 👋',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Où vas-tu aujourd'hui ?",
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          const _RechercheAVenir(),
        ],
      ),
    );
  }
}

/// Menu absent de la maquette : il garde l'accès au profil, à la
/// présentation (US01) et à la déconnexion tant que l'écran Paramètres
/// (TS11) n'existe pas.
class _MenuCompte extends StatelessWidget {
  const _MenuCompte();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VoidCallback>(
      tooltip: 'Mon compte',
      icon: const Icon(Icons.more_vert),
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () => context.push(AppRoutes.profil),
          child: const Text('Mon profil'),
        ),
        PopupMenuItem(
          value: () => context.push(AppRoutes.onboarding),
          child: const Text("Découvrir Covoit'Campus"),
        ),
        PopupMenuItem(
          value: context.read<AuthViewModel>().logout,
          child: const Text('Se déconnecter'),
        ),
      ],
    );
  }
}

/// Emplacement du formulaire de recherche de trajet.
class _RechercheAVenir extends StatelessWidget {
  const _RechercheAVenir();

  @override
  Widget build(BuildContext context) {
    return const Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Icon(Icons.search, color: AppColors.primary),
        title: Text(
          'Rechercher un trajet',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          'La recherche arrive bientôt.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}
