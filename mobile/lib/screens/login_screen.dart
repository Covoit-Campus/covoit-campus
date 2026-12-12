import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../router/app_router.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/auth_view_model.dart';

/// Écran de connexion (route publique).
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Covoit'Campus",
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Le covoiturage de la communauté universitaire',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 32),
              if (auth.errorMessage != null) ...[
                ErrorMessage(auth.errorMessage!),
                const SizedBox(height: 16),
              ],
              FilledButton(
                onPressed: auth.isLoading ? null : auth.loginDev,
                child: auth.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Se connecter (mode dev)'),
              ),
              const SizedBox(height: 8),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => context.push(AppRoutes.onboarding),
                child: const Text('Découvrir le service'),
              ),
              const SizedBox(height: 16),
              const _ApiStatus(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Petit indicateur de l'état du backend (/v1/health).
class _ApiStatus extends StatefulWidget {
  const _ApiStatus();

  @override
  State<_ApiStatus> createState() => _ApiStatusState();
}

class _ApiStatusState extends State<_ApiStatus> {
  late final Future<String> _ping;

  @override
  void initState() {
    super.initState();
    _ping = context.read<ApiService>().ping();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _ping,
      builder: (context, snapshot) {
        final texte = switch (snapshot.connectionState) {
          ConnectionState.done when snapshot.hasError => 'API injoignable',
          ConnectionState.done => 'API : ${snapshot.data}',
          _ => 'API : vérification…',
        };
        return Text(
          texte,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        );
      },
    );
  }
}
