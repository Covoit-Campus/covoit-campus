import 'package:flutter/foundation.dart';

import '../models/profil.dart';
import '../services/api_client.dart';
import '../services/profil_service.dart';

enum ProfilEtat { chargement, erreur, succes }

/// État de l'écran Profil (maquettes 12 à 14).
class ProfilViewModel extends ChangeNotifier {
  ProfilViewModel(this._service);

  final ProfilService _service;

  ProfilEtat _etat = ProfilEtat.chargement;
  Profil? _profil;
  String? _messageErreur;

  ProfilEtat get etat => _etat;
  Profil? get profil => _profil;
  String? get messageErreur => _messageErreur;

  Future<void> charger() async {
    _etat = ProfilEtat.chargement;
    _messageErreur = null;
    notifyListeners();

    try {
      _profil = await _service.fetchMe();
      _etat = ProfilEtat.succes;
    } on ApiException catch (e) {
      _messageErreur = e.message;
      _etat = ProfilEtat.erreur;
    } catch (_) {
      // JSON inattendu (champ manquant, mauvais type...).
      _messageErreur = 'Réponse inattendue du serveur.';
      _etat = ProfilEtat.erreur;
    }
    notifyListeners();
  }

  /// Après « Modifier mes informations » (TS15) : affiche le profil
  /// renvoyé par PATCH /me, sans nouvel appel au serveur.
  void remplacer(Profil profil) {
    _profil = profil;
    _etat = ProfilEtat.succes;
    _messageErreur = null;
    notifyListeners();
  }

  /// E1 : bouton « Réessayer » de l'état d'erreur.
  Future<void> reessayer() => charger();
}
