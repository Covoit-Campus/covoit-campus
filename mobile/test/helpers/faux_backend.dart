import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Faux backend qui répond aux 3 routes utilisées par l'application.
MockClient fauxBackend() {
  const utilisateur = {
    'nom': 'TEST',
    'prenom': 'Utilisateur',
    'email': 'test@etud.univ-pau.fr',
  };
  return MockClient((request) async {
    switch (request.url.path) {
      case '/api/v1/health':
        return http.Response('{"status":"ok"}', 200);
      case '/api/v1/dev/login':
        return http.Response(
          jsonEncode({
            'token': 'abc',
            'utilisateur': {'id': 1, ...utilisateur},
          }),
          200,
        );
      case '/api/v1/user':
        return http.Response(
          jsonEncode({'id_utilisateur': 1, ...utilisateur}),
          200,
        );
      default:
        return http.Response('', 404);
    }
  });
}
