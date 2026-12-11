import 'package:flutter/material.dart';

import 'services/api_client.dart';
import 'services/api_service.dart';
import 'services/token_storage.dart';
import 'theme/app_theme.dart';

void main() {
  final apiClient = ApiClient(tokenStorage: TokenStorage());
  runApp(CovoitCampusApp(apiService: ApiService(apiClient)));
}

class CovoitCampusApp extends StatelessWidget {
  const CovoitCampusApp({super.key, required this.apiService});

  final ApiService apiService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Covoit'Campus",
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: PingPage(apiService: apiService),
    );
  }
}

class PingPage extends StatelessWidget {
  const PingPage({super.key, required this.apiService});

  final ApiService apiService;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Covoit'Campus")),
      body: Center(
        child: FutureBuilder<String>(
          future: apiService.ping(),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const CircularProgressIndicator();
            }
            if (snapshot.hasError) {
              return Text('API injoignable : ${snapshot.error}');
            }
            return Text('API : ${snapshot.data}');
          },
        ),
      ),
    );
  }
}
