import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
