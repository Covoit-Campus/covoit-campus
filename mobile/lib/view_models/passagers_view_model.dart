import 'package:flutter/foundation.dart';

import '../models/passager.dart';
import '../services/api_client.dart';
import '../services/trajet_service.dart';

enum PassagersEtat { chargement, erreur, succes }

/// État de l'écran « Passagers » (maquette 121, scénario 3.5.42).
class PassagersViewModel extends ChangeNotifier {
  PassagersViewModel(this._service, this.idTrajet);

  final TrajetService _service;
  final int idTrajet;

  PassagersEtat _etat = PassagersEtat.chargement;
  List<Passager> _passagers = const [];
  String? _messageErreur;

  PassagersEtat get etat => _etat;
  List<Passager> get passagers => _passagers;
  String? get messageErreur => _messageErreur;

  /// Total des places réservées par les passagers acceptés.
  int get placesReservees =>
      _passagers.fold(0, (total, p) => total + p.nbPlaces);

  Future<void> charger() async {
    _etat = PassagersEtat.chargement;
    _messageErreur = null;
    notifyListeners();

    try {
      _passagers = await _service.fetchPassagers(idTrajet);
      _etat = PassagersEtat.succes;
    } on ApiException catch (e) {
      _messageErreur = e.message;
      _etat = PassagersEtat.erreur;
    } catch (_) {
      // JSON inattendu (champ manquant, mauvais type...).
      _messageErreur = 'Réponse inattendue du serveur.';
      _etat = PassagersEtat.erreur;
    }
    notifyListeners();
  }

  Future<void> reessayer() => charger();
}
