import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'router/app_router.dart';
import 'services/api_client.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/token_storage.dart';
import 'theme/app_theme.dart';
import 'view_models/auth_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStorage = TokenStorage();
  final apiClient = ApiClient(tokenStorage: tokenStorage);
  final authViewModel = AuthViewModel(
    AuthService(apiClient, tokenStorage),
    apiClient,
  )..init();

  runApp(CovoitCampusApp(apiClient: apiClient, authViewModel: authViewModel));
}

class CovoitCampusApp extends StatefulWidget {
  const CovoitCampusApp({
    super.key,
    required this.apiClient,
    required this.authViewModel,
  });

  final ApiClient apiClient;
  final AuthViewModel authViewModel;

  @override
  State<CovoitCampusApp> createState() => _CovoitCampusAppState();
}

class _CovoitCampusAppState extends State<CovoitCampusApp> {
  // Créé une seule fois (pas à chaque reconstruction).
  late final GoRouter _router = createRouter(widget.authViewModel);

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
        Provider<ApiService>(create: (_) => ApiService(widget.apiClient)),
        ChangeNotifierProvider<AuthViewModel>.value(
          value: widget.authViewModel,
        ),
      ],
      child: MaterialApp.router(
        title: "Covoit'Campus",
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: _router,
      ),
    );
  }
}
