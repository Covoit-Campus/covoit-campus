import 'package:flutter/foundation.dart';

import '../models/itineraire_trajet.dart';
import '../services/api_client.dart';
import '../services/trajet_service.dart';

enum ItineraireTrajetEtat { chargement, erreur, succes }

/// État de l'écran « Itinéraire du trajet » (US26, maquette 83).
class ItineraireTrajetViewModel extends ChangeNotifier {
  ItineraireTrajetViewModel(this._service, this.idTrajet);

  static const messageIntrouvable =
      "Ce trajet n'existe pas ou a été supprimé.";

  final TrajetService _service;
  final int idTrajet;

  ItineraireTrajetEtat _etat = ItineraireTrajetEtat.chargement;
  ItineraireTrajet? _itineraire;
  String? _messageErreur;
  bool _introuvable = false;

  ItineraireTrajetEtat get etat => _etat;
  ItineraireTrajet? get itineraire => _itineraire;
  String? get messageErreur => _messageErreur;

  /// Vrai si l'API a répondu 404 : inutile de proposer « Réessayer ».
  bool get introuvable => _introuvable;

  Future<void> charger() async {
    _etat = ItineraireTrajetEtat.chargement;
    _messageErreur = null;
    _introuvable = false;
    notifyListeners();

    try {
      _itineraire = await _service.fetchItineraire(idTrajet);
      _etat = ItineraireTrajetEtat.succes;
    } on ApiException catch (e) {
      _introuvable = e.statusCode == 404;
      _messageErreur = _introuvable ? messageIntrouvable : e.message;
      _etat = ItineraireTrajetEtat.erreur;
    } catch (_) {
      // json inattendu (champ manquant, mauvais type...)
      _messageErreur = 'Réponse inattendue du serveur.';
      _etat = ItineraireTrajetEtat.erreur;
    }
    notifyListeners();
  }

  Future<void> reessayer() => charger();
}
