import 'package:flutter/foundation.dart';

import '../services/api_client.dart';

enum EtatListe { chargement, erreur, succes }

/// Base commune des listes « Mes trajets » (conducteur, US09) et « Mes
/// réservations » (passager, US17) : pages de 20, à venir d'abord.
///
/// L'API renvoie les éléments à venir d'abord, puis les passés : les deux
/// boutons « À venir » et « Passés » filtrent les pages déjà chargées.
abstract class ListeAVenirViewModel<T> extends ChangeNotifier {
  EtatListe _etat = EtatListe.chargement;
  final List<T> _tous = [];
  String? _messageErreur;
  int _page = 0;
  bool _derniere = false;
  bool _chargeSuite = false;
  bool _erreurSuite = false;
  bool _passes = false;

  /// Page [page] de l'API : ses éléments et vrai si c'est la dernière.
  @protected
  Future<(List<T>, bool)> chargerPage(int page);

  /// Vrai si [element] va dans « À venir ».
  @protected
  bool estAVenir(T element);

  EtatListe get etat => _etat;
  String? get messageErreur => _messageErreur;

  /// Vrai quand le bouton « Passés » est choisi.
  bool get passes => _passes;

  /// Éléments du bouton choisi, dans l'ordre de l'API.
  List<T> get elements =>
      List.unmodifiable(_tous.where((e) => estAVenir(e) != _passes));

  /// Vrai si la liste est vide, ni à venir ni passé (A1).
  bool get aucun => _derniere && _tous.isEmpty;

  /// Vrai tant qu'une page suivante peut encore donner des éléments du
  /// bouton choisi. Pour « À venir », plus rien dès qu'un passé est chargé.
  bool get aUneSuite => !_derniere && (_passes || _tous.every(estAVenir));
  bool get chargeSuite => _chargeSuite;

  /// Vrai si la dernière page suivante n'a pas pu être chargée : on attend
  /// alors un défilement pour réessayer.
  bool get erreurSuite => _erreurSuite;

  /// Change de bouton. Les passés viennent après tous les à venir : si aucun
  /// n'est encore chargé, la page suivante est demandée tout de suite.
  void afficherPasses(bool passes) {
    if (_passes == passes) return;
    _passes = passes;
    notifyListeners();
    if (elements.isEmpty && aUneSuite) chargerSuite();
  }

  /// Charge (ou recharge) la première page.
  Future<void> charger() async {
    _etat = EtatListe.chargement;
    _messageErreur = null;
    notifyListeners();

    try {
      final (liste, derniere) = await chargerPage(1);
      _tous
        ..clear()
        ..addAll(liste);
      _page = 1;
      _derniere = derniere;
      _erreurSuite = false;
      _etat = EtatListe.succes;
    } on ApiException catch (e) {
      _messageErreur = e.message;
      _etat = EtatListe.erreur;
    } catch (_) {
      // JSON inattendu (champ manquant, mauvais type...).
      _messageErreur = 'Réponse inattendue du serveur.';
      _etat = EtatListe.erreur;
    }
    notifyListeners();
    // rien a afficher pour le bouton choisi : on continue
    if (_etat == EtatListe.succes && elements.isEmpty && aUneSuite) {
      await chargerSuite();
    }
  }

  /// Page suivante, appelée en bas de la liste. Un échec laisse la liste
  /// affichée : le prochain défilement réessaie.
  Future<void> chargerSuite() async {
    if (!aUneSuite || _chargeSuite || _etat != EtatListe.succes) return;
    _chargeSuite = true;
    _erreurSuite = false;
    notifyListeners();

    var ok = false;
    try {
      final (liste, derniere) = await chargerPage(_page + 1);
      _tous.addAll(liste);
      _page++;
      _derniere = derniere;
      ok = true;
    } catch (_) {
      // la liste deja chargee reste a l'ecran
      _erreurSuite = true;
    }
    _chargeSuite = false;
    notifyListeners();
    // toujours rien a afficher pour ce bouton : page suivante
    if (ok && elements.isEmpty && aUneSuite) await chargerSuite();
  }

  Future<void> reessayer() => charger();
}
