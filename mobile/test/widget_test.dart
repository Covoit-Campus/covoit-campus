import 'package:covoit_campus/main.dart';
import 'package:covoit_campus/services/api_client.dart';
import 'package:covoit_campus/services/api_service.dart';
import 'package:covoit_campus/services/token_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets("affiche le titre et l'état de l'API", (tester) async {
    FlutterSecureStorage.setMockInitialValues({});

    // Faux backend : répond toujours {"status": "ok"}.
    final fakeBackend = MockClient(
      (request) async => http.Response('{"status":"ok"}', 200),
    );
    final apiClient = ApiClient(
      tokenStorage: TokenStorage(),
      httpClient: fakeBackend,
    );

    await tester.pumpWidget(CovoitCampusApp(apiService: ApiService(apiClient)));
    await tester.pumpAndSettle();

    expect(find.text("Covoit'Campus"), findsOneWidget);
    expect(find.text('API : ok'), findsOneWidget);
  });
}
