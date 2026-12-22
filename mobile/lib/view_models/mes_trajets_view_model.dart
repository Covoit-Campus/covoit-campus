import '../models/mon_trajet.dart';
import '../services/trajet_service.dart';
import 'liste_a_venir_view_model.dart';

/// État de l'onglet « Conducteur » de Mes trajets (maquette 33, US09).
class MesTrajetsViewModel extends ListeAVenirViewModel<MonTrajet> {
  MesTrajetsViewModel(this._service);

  final TrajetService _service;

  /// Trajets du bouton choisi (« À venir » ou « Passés »).
  List<MonTrajet> get trajets => elements;

  @override
  Future<(List<MonTrajet>, bool)> chargerPage(int page) async {
    final resultat = await _service.fetchMesTrajets(page: page);
    return (resultat.trajets, resultat.derniere);
  }

  @override
  bool estAVenir(MonTrajet element) => element.aVenir;
}
