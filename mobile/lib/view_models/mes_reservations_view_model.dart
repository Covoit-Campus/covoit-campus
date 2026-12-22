import '../models/ma_reservation.dart';
import '../services/reservation_service.dart';
import 'liste_a_venir_view_model.dart';

/// État de l'onglet « Passager » de Mes trajets (US17, maquettes 61 à 63).
class MesReservationsViewModel extends ListeAVenirViewModel<MaReservation> {
  MesReservationsViewModel(this._service);

  final ReservationService _service;

  /// Réservations du bouton choisi (« À venir » ou « Passés »).
  List<MaReservation> get reservations => elements;

  @override
  Future<(List<MaReservation>, bool)> chargerPage(int page) async {
    final resultat = await _service.fetchMesReservations(page: page);
    return (resultat.reservations, resultat.derniere);
  }

  @override
  bool estAVenir(MaReservation element) => element.aVenir;
}
