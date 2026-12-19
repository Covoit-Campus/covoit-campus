import 'package:flutter/foundation.dart';

import '../models/adresse.dart';
import '../models/heure.dart';
import '../models/trajet_trouve.dart';
import '../services/api_client.dart';
import '../services/trajet_service.dart';
import 'publier_trajet_view_model.dart' show ModeHeure, PublierTrajetViewModel;

/// Étapes de la recherche, dans l'ordre (mêmes écrans que la publication).
enum EtapeRecherche { depart, destination, date, heure, resultats }

enum EtatResultats { chargement, erreur, succes }

/// Recherche de trajets (US14, scénario 3.5.14, TS32), connecté ou non.
///
/// Les critères se saisissent étape par étape comme pour publier un trajet.
/// L'heure est celle du cours (règle 2.4) : vers un campus, l'heure
/// d'arrivée voulue ; depuis un campus, l'heure de départ ; sinon l'heure de
/// départ libre.
class RechercheTrajetsViewModel extends ChangeNotifier {
  RechercheTrajetsViewModel(this._trajets, {DateTime Function()? horloge})
    : _horloge = horloge ?? DateTime.now;

  final TrajetService _trajets;
  final DateTime Function() _horloge;

  /// Champs où s'affichent les erreurs (A2).
  static const champDepart = 'depart';
  static const champArrivee = 'arrivee';
  static const champDate = 'date';
  static const champHeure = 'heure';
  static const champPlaces = 'places';

  /// Places demandées au plus : une voiture de 5 places, conducteur compris
  /// (même valeur par défaut que la publication).
  static const placesMax = PublierTrajetViewModel.placesVehiculeParDefaut - 1;

  EtapeRecherche _etape = EtapeRecherche.depart;
  Adresse? _depart;
  Adresse? _arrivee;
  late DateTime _date = _aujourdHui;
  Heure? _heure;
  int _places = 1;
  final Map<String, String> _erreurs = {};

  EtatResultats _etat = EtatResultats.chargement;
  String? _erreurResultats;
  final List<TrajetTrouve> _resultats = [];
  int _page = 0;
  bool _derniere = true;
  int _total = 0;
  bool _chargementSuite = false;
  String? _message;

  /// Ouverture depuis l'accueil : étape où l'écran se ferme une fois
  /// validée, et étape où le retour le ferme.
  EtapeRecherche? _finEdition;
  EtapeRecherche? _debutEdition;

  EtapeRecherche get etape => _etape;
  Adresse? get depart => _depart;
  Adresse? get arrivee => _arrivee;
  DateTime get date => _date;
  Heure? get heure => _heure;
  int get places => _places;

  /// Message à afficher sous un champ (null si aucun).
  String? erreur(String champ) => _erreurs[champ];

  EtatResultats get etat => _etat;
  String? get erreurResultats => _erreurResultats;
  List<TrajetTrouve> get resultats => List.unmodifiable(_resultats);
  int get total => _total;
  bool get aUneSuite => !_derniere;
  bool get chargementSuite => _chargementSuite;

  /// Message temporaire (AppSnackBar) : l'écran le lit une seule fois.
  String? prendreMessage() {
    final message = _message;
    _message = null;
    return message;
  }

  DateTime get _aujourdHui {
    final maintenant = _horloge();
    return DateTime(maintenant.year, maintenant.month, maintenant.day);
  }

  DateTime get premierJour => _aujourdHui;

  /// Comme la publication : jusqu'à 3 mois à l'avance.
  DateTime get dernierJour =>
      DateTime(_aujourdHui.year, _aujourdHui.month + 3, _aujourdHui.day);

  ModeHeure get modeHeure {
    if (_arrivee?.estCampus ?? false) return ModeHeure.arriveeCampus;
    if (_depart?.estCampus ?? false) return ModeHeure.departCampus;
    return ModeHeure.depart;
  }

  /// Vers un campus : les résultats mettent l'heure d'arrivée en avant.
  bool get versUnCampus => modeHeure == ModeHeure.arriveeCampus;

  /// Débuts de cours vers un campus, fins de cours depuis un campus.
  List<Heure> get heuresFrequentes => switch (modeHeure) {
    ModeHeure.arriveeCampus => PublierTrajetViewModel.debutsDeCours,
    ModeHeure.departCampus => PublierTrajetViewModel.finsDeCours,
    ModeHeure.depart => const [],
  };

  /// Vrai si le visiteur a commencé à remplir le formulaire.
  bool get aUneSaisie => _depart != null || _arrivee != null || _heure != null;

  /// Ouvre la recherche sur [etape]. [seule] : depuis un champ de l'accueil,
  /// l'écran se ferme une fois l'étape validée (la date continue jusqu'à
  /// l'heure).
  void commencer(EtapeRecherche etape, {bool seule = false}) {
    _etape = etape;
    _debutEdition = etape;
    _finEdition = !seule
        ? null
        : etape == EtapeRecherche.date
        ? EtapeRecherche.heure
        : etape;
    notifyListeners();
  }

  /// « Rechercher un trajet » de l'accueil : lance la recherche, ou ouvre la
  /// première étape incomplète avec son message (A2).
  void lancer() {
    _finEdition = null;
    final manque = _depart == null
        ? EtapeRecherche.depart
        : _arrivee == null
        ? EtapeRecherche.destination
        : _heure == null
        ? EtapeRecherche.heure
        : null;
    if (manque == null) {
      // retour depuis les résultats : on revient à l'accueil
      _debutEdition = EtapeRecherche.resultats;
      rechercher();
      return;
    }
    _debutEdition = manque;
    _etape = manque;
    valider();
  }

  void choisirDepart(Adresse? adresse) =>
      _changer(champDepart, () => _depart = adresse);

  void choisirArrivee(Adresse? adresse) =>
      _changer(champArrivee, () => _arrivee = adresse);

  void choisirDate(DateTime jour) => _changer(
    champDate,
    () => _date = DateTime(jour.year, jour.month, jour.day),
  );

  void choisirHeure(Heure heure) => _changer(champHeure, () => _heure = heure);

  void ajouterPlace() =>
      _changer(champPlaces, () => _places = (_places + 1).clamp(1, placesMax));

  void retirerPlace() =>
      _changer(champPlaces, () => _places = (_places - 1).clamp(1, placesMax));

  void _changer(String champ, VoidCallback affecter) {
    final mode = modeHeure;
    affecter();
    _erreurs.remove(champ);
    // l'heure choisie n'a plus le même sens (arrivée ou départ)
    if (modeHeure != mode) _heure = null;
    notifyListeners();
  }

  /// Bouton de chaque étape : vérifie l'étape puis passe à la suivante.
  /// Après l'heure, lance la recherche. Renvoie true quand l'écran doit se
  /// fermer (étape ouverte seule depuis l'accueil).
  bool valider() {
    final erreur = switch (_etape) {
      EtapeRecherche.depart =>
        _depart == null
            ? (champDepart, 'Choisissez une adresse de départ.')
            : null,
      EtapeRecherche.destination => _verifierDestination(),
      EtapeRecherche.date => _verifierDate(),
      EtapeRecherche.heure => _verifierHeure(),
      EtapeRecherche.resultats => null,
    };
    if (erreur != null) {
      _erreurs[erreur.$1] = erreur.$2;
      notifyListeners();
      return false;
    }
    if (_etape == _finEdition) {
      _finEdition = null;
      notifyListeners();
      return true;
    }
    if (_etape == EtapeRecherche.heure) {
      rechercher();
      return false;
    }
    if (_etape != EtapeRecherche.resultats) {
      _etape = EtapeRecherche.values[_etape.index + 1];
      notifyListeners();
    }
    return false;
  }

  (String, String)? _verifierDestination() {
    final arrivee = _arrivee;
    if (arrivee == null) {
      return (champArrivee, 'Choisissez une adresse de destination.');
    }
    final depart = _depart;
    if (depart != null && _memeLieu(depart, arrivee)) {
      return (champArrivee, "L'arrivée doit être différente du départ.");
    }
    return null;
  }

  static bool _memeLieu(Adresse a, Adresse b) =>
      (a.idCampus != null && a.idCampus == b.idCampus) ||
      (a.latitude == b.latitude && a.longitude == b.longitude);

  (String, String)? _verifierDate() => _date.isBefore(_aujourdHui)
      ? (champDate, 'La date ne peut pas être passée.')
      : null;

  (String, String)? _verifierHeure() {
    final h = _heure;
    if (h == null) {
      return (
        champHeure,
        versUnCampus
            ? "Choisissez l'heure de votre cours."
            : 'Choisissez une heure de départ.',
      );
    }
    // vers un campus, un cours déjà commencé ne donnera aucun trajet
    final choisie = DateTime(
      _date.year,
      _date.month,
      _date.day,
      h.heure,
      h.minute,
    );
    if (versUnCampus && !choisie.isAfter(_horloge())) {
      return (
        champHeure,
        'Ce cours a déjà commencé : choisissez une autre heure.',
      );
    }
    return null;
  }

  /// Première page des résultats (maquette « recherche-en-cours »).
  Future<void> rechercher() async {
    _etape = EtapeRecherche.resultats;
    _etat = EtatResultats.chargement;
    _erreurResultats = null;
    _resultats.clear();
    _page = 0;
    _derniere = true;
    _total = 0;
    notifyListeners();
    await _chargerPage(1);
  }

  Future<void> reessayer() => rechercher();

  /// Page suivante (pagination, maquettes 52 à 54).
  Future<void> chargerSuite() async {
    if (_derniere || _chargementSuite || _etat != EtatResultats.succes) return;
    _chargementSuite = true;
    notifyListeners();
    await _chargerPage(_page + 1);
  }

  Future<void> _chargerPage(int page) async {
    final depart = _depart;
    final arrivee = _arrivee;
    if (depart == null || arrivee == null) return;
    try {
      final resultat = await _trajets.rechercher(
        depart: depart,
        arrivee: arrivee,
        date: _date,
        heure: versUnCampus ? null : _heure,
        heureArrivee: versUnCampus ? _heure : null,
        places: _places,
        page: page,
      );
      _resultats.addAll(resultat.trajets);
      _page = page;
      _derniere = resultat.derniere;
      _total = resultat.total;
      _etat = EtatResultats.succes;
    } on ValidationException catch (e) {
      // A2 : retour à l'étape du premier critère refusé, message dessous
      _afficherErreursCriteres(e);
    } on ApiException catch (e) {
      _echec(e.message);
    } catch (_) {
      _echec('Réponse inattendue du serveur.');
    }
    _chargementSuite = false;
    notifyListeners();
  }

  void _echec(String message) {
    if (_resultats.isEmpty) {
      _erreurResultats = message;
      _etat = EtatResultats.erreur;
    } else {
      // la liste déjà affichée reste : message temporaire
      _message = message;
    }
  }

  void _afficherErreursCriteres(ValidationException e) {
    EtapeRecherche? premiere;
    for (final MapEntry(key: cle, value: message) in e.erreurs.entries) {
      final (champ, etape) = switch (cle) {
        'ville_depart' ||
        'id_campus_depart' => (champDepart, EtapeRecherche.depart),
        'ville_arrivee' ||
        'id_campus_arrivee' => (champArrivee, EtapeRecherche.destination),
        'date' => (champDate, EtapeRecherche.date),
        _ => (champHeure, EtapeRecherche.heure),
      };
      _erreurs.putIfAbsent(champ, () => message);
      if (premiere == null || etape.index < premiere.index) premiere = etape;
    }
    _etape = premiere ?? EtapeRecherche.heure;
    if (_erreurs.isEmpty) _erreurs[champHeure] = e.message;
  }

  /// « Modifier ma recherche » (A1) : retour aux critères, gardés tels quels.
  void modifierRecherche() {
    _etape = EtapeRecherche.depart;
    _debutEdition = EtapeRecherche.depart;
    _finEdition = null;
    notifyListeners();
  }

  /// Étape précédente (flèche ou bouton retour du téléphone). Renvoie false
  /// sur la première étape, ou sur celle ouverte depuis l'accueil : l'écran
  /// se ferme.
  bool retour() {
    if (_etape == EtapeRecherche.depart || _etape == _debutEdition) {
      _finEdition = null;
      return false;
    }
    _etape = EtapeRecherche.values[_etape.index - 1];
    notifyListeners();
    return true;
  }
}
