import 'package:flutter/foundation.dart';

import '../models/ma_reservation.dart';
import '../models/trajet_detail.dart';
import '../services/api_client.dart';
import '../services/reservation_service.dart';
import '../services/trajet_service.dart';

/// État de l'écran « Récapitulatif » (US16, TS42, maquettes 58 et 59) : le
/// nombre de places et le lieu de montée, puis la demande envoyée à l'API.
class ReserverTrajetViewModel extends ChangeNotifier {
  ReserverTrajetViewModel(
    this._reservations,
    this._trajets,
    this._trajet, {
    this.onReserve,
  });

  final ReservationService _reservations;
  final TrajetService _trajets;

  /// Appelé une fois la demande envoyée (« Mes réservations » se recharge).
  final VoidCallback? onReserve;

  TrajetDetail _trajet;
  int _places = 1;
  PointRendezVous? _point;
  bool _envoi = false;
  String? _erreur;
  MaReservation? _reservation;

  TrajetDetail get trajet => _trajet;
  int get places => _places;

  /// Point de rendez-vous choisi, null pour monter au départ.
  PointRendezVous? get point => _point;

  /// Vrai pendant l'appel à l'API : le bouton est désactivé.
  bool get envoi => _envoi;

  /// Message à afficher sous le formulaire (409, réseau...).
  String? get erreur => _erreur;

  /// Demande créée par l'API, null tant qu'elle n'est pas envoyée.
  MaReservation? get reservation => _reservation;

  /// A2 : plus assez de places depuis l'ouverture de l'écran.
  bool get placesInsuffisantes => _places > _trajet.placesLibres;

  bool get peutRetirer => _places > 1 && !_envoi;
  bool get peutAjouter => _places < _trajet.placesLibres && !_envoi;
  bool get peutConfirmer => !_envoi && !placesInsuffisantes;

  void retirerPlace() {
    if (peutRetirer) _changerPlaces(_places - 1);
  }

  void ajouterPlace() {
    if (peutAjouter) _changerPlaces(_places + 1);
  }

  void _changerPlaces(int places) {
    _places = places;
    // le message reste tant que la demande depasse les places libres
    if (!placesInsuffisantes) _erreur = null;
    notifyListeners();
  }

  void choisirPoint(PointRendezVous? point) {
    if (_envoi) return;
    _point = point;
    notifyListeners();
  }

  /// Envoie la demande. En cas de refus, [erreur] dit pourquoi.
  Future<void> confirmer() async {
    if (!peutConfirmer) return;

    _envoi = true;
    _erreur = null;
    notifyListeners();

    try {
      _reservation = await _reservations.reserver(
        _trajet.idTrajet,
        places: _places,
        idPoint: _point?.id,
      );
      onReserve?.call();
    } on ApiException catch (e) {
      // 409 : places, demande deja en cours ou trajet indisponible ; le
      // message vient de l'api
      _erreur = e.message;
      if (e.statusCode == 409) await _actualiserTrajet();
    } catch (_) {
      _erreur = 'Réponse inattendue du serveur.';
    }
    _envoi = false;
    notifyListeners();
  }

  /// Relit les places libres, qui ont pu changer depuis l'ouverture.
  Future<void> _actualiserTrajet() async {
    try {
      _trajet = await _trajets.fetchTrajet(_trajet.idTrajet);
    } catch (_) {
      // le message du 409 suffit
    }
  }
}
