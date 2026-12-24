import 'package:flutter/foundation.dart';

import '../models/ma_reservation.dart';
import '../services/reservation_service.dart';
import 'liste_a_venir_view_model.dart';

/// État de l'onglet « Passager » de Mes trajets (US17, maquettes 61 à 63).
class MesReservationsViewModel extends ListeAVenirViewModel<MaReservation> {
  MesReservationsViewModel(this._service, {this._nouvelleDemande}) {
    _nouvelleDemande?.addListener(charger);
  }

  final ReservationService _service;

  /// Prévient qu'une demande vient d'être envoyée (TS42) : l'onglet reste
  /// ouvert en arrière-plan, sa liste doit se recharger.
  final Listenable? _nouvelleDemande;
  bool _ferme = false;

  /// Réservations du bouton choisi (« À venir » ou « Passés »).
  List<MaReservation> get reservations => elements;

  @override
  Future<(List<MaReservation>, bool)> chargerPage(int page) async {
    final resultat = await _service.fetchMesReservations(page: page);
    return (resultat.reservations, resultat.derniere);
  }

  @override
  bool estAVenir(MaReservation element) => element.aVenir;

  @override
  void notifyListeners() {
    // un chargement peut se terminer apres la fermeture de l'ecran
    if (!_ferme) super.notifyListeners();
  }

  @override
  void dispose() {
    _ferme = true;
    _nouvelleDemande?.removeListener(charger);
    super.dispose();
  }
}
