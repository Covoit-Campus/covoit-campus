import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stockage chiffré du jeton d'authentification
/// (Keychain sur iOS, Keystore sur Android).
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'auth_token';
  static const _cleAppareil = 'appareil';

  final FlutterSecureStorage _storage;

  Future<String?> read() => _storage.read(key: _key);

  Future<void> save(String token) => _storage.write(key: _key, value: token);

  Future<void> clear() => _storage.delete(key: _key);

  /// Nom de cet appareil pour l'API (ex. « android-3f9a2c41 »).
  ///
  /// Le backend garde un seul jeton par nom d'appareil : la partie aléatoire
  /// évite que deux téléphones du même membre se déconnectent l'un l'autre.
  Future<String> nomAppareil() async {
    final connu = await _storage.read(key: _cleAppareil);
    if (connu != null) return connu;

    final hasard = Random.secure();
    final suffixe = [
      for (var i = 0; i < 4; i++)
        hasard.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    final nom = '${defaultTargetPlatform.name}-$suffixe';
    await _storage.write(key: _cleAppareil, value: nom);
    return nom;
  }
}
