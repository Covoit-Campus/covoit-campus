import '../models/adresse.dart';
import 'api_client.dart';

/// Suggestions d'adresses et liste des campus (TS21).
class AdresseService {
  AdresseService(this._client);

  final ApiClient _client;

  /// GET /v1/adresses?q= : 5 suggestions au maximum, vide si l'adresse est
  /// introuvable. Réservé aux membres connectés.
  Future<List<Adresse>> suggerer(String recherche) async => _lire(
    await _client.get('/v1/adresses?q=${Uri.encodeQueryComponent(recherche)}'),
    Adresse.fromJson,
  );

  /// GET /v1/campus, accessible sans connexion.
  Future<List<Adresse>> fetchCampus() async =>
      _lire(await _client.get('/v1/campus'), Adresse.depuisCampus);

  List<Adresse> _lire(
    dynamic body,
    Adresse Function(Map<String, dynamic>) lire,
  ) => [
    for (final ligne in (body as Map<String, dynamic>)['data'] as List<dynamic>)
      lire(ligne as Map<String, dynamic>),
  ];
}
