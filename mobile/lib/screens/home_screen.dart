import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../router/app_router.dart';
import '../view_models/auth_view_model.dart';

/// Accueil (route privée : membres connectés uniquement).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final utilisateur = auth.utilisateur;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Covoit'Campus"),
        actions: [
          IconButton(
            tooltip: 'Mon profil',
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.push(AppRoutes.profil),
          ),
          IconButton(
            tooltip: "Découvrir Covoit'Campus",
            icon: const Icon(Icons.info_outline),
            onPressed: () => context.push(AppRoutes.onboarding),
          ),
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: auth.logout,
          ),
        ],
      ),
      body: Center(
        child: Text(
          utilisateur == null ? '' : 'Bonjour ${utilisateur.prenom}',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
    );
  }
}
