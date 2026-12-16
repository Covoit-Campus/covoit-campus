import 'package:flutter/foundation.dart';

import '../models/mon_trajet.dart';
import '../services/api_client.dart';
import '../services/trajet_service.dart';

enum MesTrajetsEtat { chargement, erreur, succes }

/// État de l'écran « Mes trajets » (maquette 33, US09).
class MesTrajetsViewModel extends ChangeNotifier {
  MesTrajetsViewModel(this._service);

  final TrajetService _service;

  MesTrajetsEtat _etat = MesTrajetsEtat.chargement;
  final List<MonTrajet> _trajets = [];
  String? _messageErreur;
  int _page = 0;
  bool _derniere = false;
  bool _chargeSuite = false;

  MesTrajetsEtat get etat => _etat;
  List<MonTrajet> get trajets => List.unmodifiable(_trajets);
  String? get messageErreur => _messageErreur;

  /// Vrai tant qu'une page suivante existe.
  bool get aUneSuite => !_derniere;
  bool get chargeSuite => _chargeSuite;

  /// Charge (ou recharge) la première page.
  Future<void> charger() async {
    _etat = MesTrajetsEtat.chargement;
    _messageErreur = null;
    notifyListeners();

    try {
      final page = await _service.fetchMesTrajets();
      _trajets
        ..clear()
        ..addAll(page.trajets);
      _page = 1;
      _derniere = page.derniere;
      _etat = MesTrajetsEtat.succes;
    } on ApiException catch (e) {
      _messageErreur = e.message;
      _etat = MesTrajetsEtat.erreur;
    } catch (_) {
      // JSON inattendu (champ manquant, mauvais type...).
      _messageErreur = 'Réponse inattendue du serveur.';
      _etat = MesTrajetsEtat.erreur;
    }
    notifyListeners();
  }

  /// Page suivante, appelée en bas de la liste. Un échec laisse la liste
  /// affichée : le prochain défilement réessaie.
  Future<void> chargerSuite() async {
    if (_derniere || _chargeSuite || _etat != MesTrajetsEtat.succes) return;
    _chargeSuite = true;
    notifyListeners();

    try {
      final page = await _service.fetchMesTrajets(page: _page + 1);
      _trajets.addAll(page.trajets);
      _page++;
      _derniere = page.derniere;
    } catch (_) {
      // la liste deja chargee reste a l'ecran
    }
    _chargeSuite = false;
    notifyListeners();
  }

  Future<void> reessayer() => charger();
}
