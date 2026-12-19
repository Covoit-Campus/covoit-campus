import 'package:flutter/foundation.dart';

import '../models/passager.dart';
import '../models/trajet_detail.dart';
import '../services/api_client.dart';
import '../services/trajet_service.dart';

enum DetailTrajetEtat { chargement, erreur, succes }

/// État de l'écran « Détail du trajet » (US15, maquettes 55 à 57).
///
/// Pour le conducteur, charge aussi ses passagers acceptés (TS37). Une
/// erreur sur cette liste n'empêche pas d'afficher le trajet.
class DetailTrajetViewModel extends ChangeNotifier {
  DetailTrajetViewModel(this._service, this.idTrajet);

  static const messageIntrouvable = "Ce trajet n'existe pas ou a été supprimé.";

  final TrajetService _service;
  final int idTrajet;

  DetailTrajetEtat _etat = DetailTrajetEtat.chargement;
  TrajetDetail? _trajet;
  String? _messageErreur;
  bool _introuvable = false;

  List<Passager>? _passagers;
  bool _erreurPassagers = false;
  bool _modifie = false;

  DetailTrajetEtat get etat => _etat;
  TrajetDetail? get trajet => _trajet;
  String? get messageErreur => _messageErreur;

  /// Vrai si l'API a répondu 404 (A1) : inutile de proposer « Réessayer ».
  bool get introuvable => _introuvable;

  /// Passagers acceptés (conducteur seulement), null pendant le chargement.
  List<Passager>? get passagers => _passagers;
  bool get erreurPassagers => _erreurPassagers;

  /// Vrai si le trajet a été modifié : « Mes trajets » doit se recharger.
  bool get modifie => _modifie;

  Future<void> charger() async {
    _etat = DetailTrajetEtat.chargement;
    _messageErreur = null;
    _introuvable = false;
    _passagers = null;
    _erreurPassagers = false;
    notifyListeners();

    try {
      _trajet = await _service.fetchTrajet(idTrajet);
      _etat = DetailTrajetEtat.succes;
    } on ApiException catch (e) {
      _introuvable = e.statusCode == 404;
      _messageErreur = _introuvable ? messageIntrouvable : e.message;
      _etat = DetailTrajetEtat.erreur;
    } catch (_) {
      // json inattendu (champ manquant, mauvais type...)
      _messageErreur = 'Réponse inattendue du serveur.';
      _etat = DetailTrajetEtat.erreur;
    }
    notifyListeners();

    // le trajet s'affiche tout de suite, les passagers arrivent ensuite
    if (_etat == DetailTrajetEtat.succes && _trajet!.estConducteur) {
      await chargerPassagers();
    }
  }

  Future<void> reessayer() => charger();

  /// Affiche le trajet renvoyé par la modification (TS28, maquette 37). Les
  /// passagers sont rechargés : leur point de rendez-vous a pu changer.
  Future<void> mettreAJour(TrajetDetail trajet) async {
    _trajet = trajet;
    _modifie = true;
    await chargerPassagers();
  }

  Future<void> chargerPassagers() async {
    _passagers = null;
    _erreurPassagers = false;
    notifyListeners();

    try {
      _passagers = await _service.fetchPassagers(idTrajet);
    } catch (_) {
      _erreurPassagers = true;
    }
    notifyListeners();
  }
}
