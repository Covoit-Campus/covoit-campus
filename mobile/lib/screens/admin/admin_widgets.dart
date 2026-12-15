import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../view_models/auth_view_model.dart';

/// Structure commune aux deux accueils d'administration : bandeau du rôle,
/// contenu, puis « Se déconnecter » en bas de l'écran.
class AdminAccueilLayout extends StatelessWidget {
  const AdminAccueilLayout({
    super.key,
    required this.role,
    required this.titre,
    required this.children,
  });

  final String role;
  final String titre;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.white,
        centerTitle: false,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        title: const Text(
          'Administration',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Bandeau(role: role, titre: titre),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            backgroundColor: AppColors.white,
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.border),
          ),
          onPressed: context.read<AuthViewModel>().logout,
          child: const Text('Se déconnecter'),
        ),
      ),
    );
  }
}

/// Bandeau sombre : rôle de l'administrateur et ce qu'il gère.
class _Bandeau extends StatelessWidget {
  const _Bandeau({required this.role, required this.titre});

  final String role;
  final String titre;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.textPrimary,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        children: [
          const Icon(Icons.shield_outlined, color: AppColors.primaryOnDark),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  role.toUpperCase(),
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.primaryOnDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  titre,
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Icône sombre sur un rond clair.
class AdminIcone extends StatelessWidget {
  const AdminIcone(this.icone, {super.key});

  final IconData icone;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 18,
      backgroundColor: AppColors.background,
      child: Icon(icone, size: 20, color: AppColors.textPrimary),
    );
  }
}
