import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

/// Navigateur intégré utilisé pour la page de connexion Keycloak.
/// Isolé dans une classe pour pouvoir le remplacer dans les tests.
class NavigateurAuth {
  const NavigateurAuth();

  /// Schéma du deep link de retour : covoitcampus://auth
  /// (aussi déclaré dans AndroidManifest.xml).
  static const schemaRetour = 'covoitcampus';

  /// Ouvre [url] et attend le retour dans l'application.
  /// Renvoie null si l'utilisateur ferme le navigateur.
  ///
  /// Ne jamais afficher l'adresse renvoyée dans les logs : elle contient
  /// le code de connexion.
  Future<Uri?> ouvrir(Uri url) async {
    try {
      final retour = await FlutterWebAuth2.authenticate(
        url: url.toString(),
        callbackUrlScheme: schemaRetour,
        // Sans cookies partagés : on peut changer de compte à chaque essai.
        options: const FlutterWebAuth2Options(preferEphemeral: true),
      );
      return Uri.parse(retour);
    } on PlatformException catch (e) {
      if (e.code == 'CANCELED') return null;
      rethrow;
    }
  }
}
