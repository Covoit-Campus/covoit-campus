import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Faux backend qui répond aux routes utilisées par l'application.
/// [role] : rôle du compte connecté.
/// [requetes] reçoit chaque appel. Quand [sessionExpiree] renvoie vrai,
/// l'API répond 401 à tout. [echange] remplace la réponse à l'échange du code.
MockClient fauxBackend({
  String role = 'membre',
  List<http.Request>? requetes,
  bool Function()? sessionExpiree,
  http.Response Function()? echange,
}) {
  const utilisateur = {
    'nom': 'TEST',
    'prenom': 'Utilisateur',
    'email': 'test@etud.univ-pau.fr',
  };
  // Après POST /voitures, /me renvoie le véhicule ajouté.
  var voitureAjoutee = false;
  return MockClient((request) async {
    requetes?.add(request);
    if (sessionExpiree?.call() ?? false) {
      return http.Response('{"message":"Unauthenticated."}', 401);
    }
    final voiture = {
      'plaque_immatriculation': 'AB-123-CD',
      'marque': 'Peugeot',
      'modele': '208',
      'couleur': 'Blanche',
      'nb_places': 4,
      'peut_modifier': true,
    };
    switch (request.url.path) {
      case '/api/v1/voitures':
        voitureAjoutee = true;
        return http.Response(jsonEncode({'data': voiture}), 201);
      case '/api/v1/voitures/AB-123-CD':
        return http.Response(jsonEncode({'data': voiture}), 200);
      case '/api/v1/health':
        return http.Response('{"status":"ok"}', 200);
      case '/api/v1/auth/token':
        if (echange != null) return echange();
        return http.Response(
          '{"token":"abc","type":"Bearer","expire_le":null,"role":"membre"}',
          200,
        );
      case '/api/v1/auth/logout':
        return http.Response('{"message":"ok"}', 200);
      case '/api/v1/dev/login':
        return http.Response(
          jsonEncode({
            'token': 'abc',
            'utilisateur': {'id': 1, 'role_utilisateur': role, ...utilisateur},
          }),
          200,
        );
      case '/api/v1/user':
        return http.Response(
          jsonEncode({
            'id_utilisateur': 1,
            'role_utilisateur': role,
            ...utilisateur,
          }),
          200,
        );
      case '/api/v1/me':
        return http.Response(
          jsonEncode({
            'data': {
              'id_utilisateur': 1,
              'nom': 'TEST',
              'prenom': 'Utilisateur',
              'email_universitaire': 'test@etud.univ-pau.fr',
              'type_membre': 'étudiant',
              'universite': {'id_universite': 1, 'nom_univ': 'UPPA'},
              'voitures': [if (voitureAjoutee) voiture],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      default:
        return http.Response('', 404);
    }
  });
}
