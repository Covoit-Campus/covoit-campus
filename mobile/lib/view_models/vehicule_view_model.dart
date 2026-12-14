import 'package:flutter/foundation.dart';

import '../services/api_client.dart';
import '../services/vehicule_service.dart';

enum VehiculeEtat { chargement, erreur, succes }

/// État de l'écran Fiche véhicule (maquettes 111 et 112).
class VehiculeViewModel extends ChangeNotifier {
  VehiculeViewModel(this._service, this.plaque);

  final VehiculeService _service;
  final String plaque;

  VehiculeEtat _etat = VehiculeEtat.chargement;
  FicheVehiculeDonnees? _fiche;
  String? _messageErreur;

  VehiculeEtat get etat => _etat;
  FicheVehiculeDonnees? get fiche => _fiche;
  String? get messageErreur => _messageErreur;

  Future<void> charger() async {
    _etat = VehiculeEtat.chargement;
    _messageErreur = null;
    notifyListeners();

    try {
      _fiche = await _service.fetchVehicule(plaque);
      _etat = VehiculeEtat.succes;
    } on ApiException catch (e) {
      _messageErreur = e.statusCode == 404
          ? "Ce véhicule n'existe pas ou a été supprimé."
          : e.message;
      _etat = VehiculeEtat.erreur;
    } catch (_) {
      // JSON inattendu (champ manquant, mauvais type...).
      _messageErreur = 'Réponse inattendue du serveur.';
      _etat = VehiculeEtat.erreur;
    }
    notifyListeners();
  }

  Future<void> reessayer() => charger();
}
