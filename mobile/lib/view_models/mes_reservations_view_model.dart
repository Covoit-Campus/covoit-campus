import 'package:flutter/foundation.dart';

import '../models/ma_reservation.dart';
import '../services/api_client.dart';
import '../services/reservation_service.dart';

enum MesReservationsEtat { chargement, erreur, succes }

/// État de l'onglet « Passager » de Mes trajets (US17, maquettes 61 à 63).
///
/// L'API renvoie les réservations à venir d'abord, puis les passées : les
/// deux boutons « À venir » et « Passés » filtrent les pages déjà chargées.
class MesReservationsViewModel extends ChangeNotifier {
  MesReservationsViewModel(this._service);

  final ReservationService _service;

  MesReservationsEtat _etat = MesReservationsEtat.chargement;
  final List<MaReservation> _reservations = [];
  String? _messageErreur;
  int _page = 0;
  bool _derniere = false;
  bool _chargeSuite = false;
  bool _erreurSuite = false;
  bool _passes = false;

  MesReservationsEtat get etat => _etat;
  String? get messageErreur => _messageErreur;

  /// Vrai quand le bouton « Passés » est choisi.
  bool get passes => _passes;

  /// Réservations du bouton choisi, dans l'ordre de l'API.
  List<MaReservation> get reservations => List.unmodifiable(
    _reservations.where((r) => r.aVenir != _passes),
  );

  /// Vrai si le membre n'a aucune réservation, ni à venir ni passée (A1).
  bool get aucune => _derniere && _reservations.isEmpty;

  /// Vrai tant qu'une page suivante peut encore donner des réservations du
  /// bouton choisi. Pour « À venir », plus rien dès qu'une passée est chargée.
  bool get aUneSuite =>
      !_derniere && (_passes || _reservations.every((r) => r.aVenir));
  bool get chargeSuite => _chargeSuite;

  /// Vrai si la dernière page suivante n'a pas pu être chargée : on attend
  /// alors un défilement pour réessayer.
  bool get erreurSuite => _erreurSuite;

  /// Change de bouton. Les passées viennent après toutes les à venir : si
  /// aucune n'est encore chargée, la page suivante est demandée tout de suite.
  void afficherPasses(bool passes) {
    if (_passes == passes) return;
    _passes = passes;
    notifyListeners();
    if (reservations.isEmpty && aUneSuite) chargerSuite();
  }

  /// Charge (ou recharge) la première page.
  Future<void> charger() async {
    _etat = MesReservationsEtat.chargement;
    _messageErreur = null;
    notifyListeners();

    try {
      final page = await _service.fetchMesReservations();
      _reservations
        ..clear()
        ..addAll(page.reservations);
      _page = 1;
      _derniere = page.derniere;
      _etat = MesReservationsEtat.succes;
    } on ApiException catch (e) {
      _messageErreur = e.message;
      _etat = MesReservationsEtat.erreur;
    } catch (_) {
      // JSON inattendu (champ manquant, mauvais type...).
      _messageErreur = 'Réponse inattendue du serveur.';
      _etat = MesReservationsEtat.erreur;
    }
    notifyListeners();
    // une page sans passee alors que « Passés » est choisi : on continue
    if (_etat == MesReservationsEtat.succes &&
        reservations.isEmpty &&
        aUneSuite) {
      await chargerSuite();
    }
  }

  /// Page suivante, appelée en bas de la liste. Un échec laisse la liste
  /// affichée : le prochain défilement réessaie.
  Future<void> chargerSuite() async {
    if (!aUneSuite || _chargeSuite || _etat != MesReservationsEtat.succes) {
      return;
    }
    _chargeSuite = true;
    _erreurSuite = false;
    notifyListeners();

    var ok = false;
    try {
      final page = await _service.fetchMesReservations(page: _page + 1);
      _reservations.addAll(page.reservations);
      _page++;
      _derniere = page.derniere;
      ok = true;
    } catch (_) {
      // la liste deja chargee reste a l'ecran
      _erreurSuite = true;
    }
    _chargeSuite = false;
    notifyListeners();
    // toujours rien a afficher pour ce bouton : page suivante
    if (ok && reservations.isEmpty && aUneSuite) await chargerSuite();
  }

  Future<void> reessayer() => charger();
}
