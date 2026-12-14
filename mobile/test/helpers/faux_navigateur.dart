import 'package:covoit_campus/services/navigateur_auth.dart';

/// Faux navigateur intégré : renvoie [retour] sans rien ouvrir
/// (null = navigateur fermé par l'utilisateur).
class FauxNavigateur implements NavigateurAuth {
  FauxNavigateur([String? retour])
    : _reponse = (() async => retour == null ? null : Uri.parse(retour));

  FauxNavigateur.avec(this._reponse);

  final Future<Uri?> Function() _reponse;

  /// Adresses ouvertes, dans l'ordre.
  final ouvertures = <Uri>[];

  @override
  Future<Uri?> ouvrir(Uri url) {
    ouvertures.add(url);
    return _reponse();
  }
}
