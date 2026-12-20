import 'package:flutter/foundation.dart';

import '../models/adresse.dart';
import '../models/heure.dart';
import '../models/itineraire.dart';
import '../models/profil.dart';
import '../models/vehicule.dart';
import '../services/api_client.dart';
import '../services/itineraire_service.dart';
import '../services/profil_service.dart';
import '../services/trajet_service.dart';

// Heure était définie ici : les fichiers qui importent ce view model la
// trouvent toujours.
export '../models/heure.dart';

/// Étapes de la publication (maquettes 23 à 30), dans l'ordre.
enum EtapePublication {
  depart,
  destination,
  date,
  heure,
  places,
  verification,
  recapitulatif,
  publie,
}

enum ChargementPublication { chargement, erreur, pret }

/// Sens de l'heure demandée à l'étape Heure.
///
/// Chacun saisit l'heure de son cours : vers un campus, l'heure d'arrivée
/// (début du cours) et l'appli calcule le départ ; depuis un campus, l'heure
/// de départ (fin du cours) ; sinon, simplement l'heure de départ.
enum ModeHeure { arriveeCampus, departCampus, depart }

/// Point de rendez-vous en cours de saisie : un endroit sur la route où des
/// passagers peuvent monter. [adresse] est null tant qu'aucune suggestion
/// n'est choisie.
class PointPublication {
  Adresse? adresse;
}

/// Publication d'un trajet (US08, scénario 3.5.8, TS24).
///
/// Les champs sont vérifiés étape par étape dans l'application, puis le
/// serveur vérifie tout à nouveau à l'envoi (422 sous chaque ligne du
/// récapitulatif, 409 pour un créneau déjà pris ou 4 trajets le même jour).
class PublierTrajetViewModel extends ChangeNotifier {
  PublierTrajetViewModel({
    required this._profils,
    required this._itineraires,
    required this._trajets,
    DateTime Function()? horloge,
  }) : _horloge = horloge ?? DateTime.now;

  final ProfilService _profils;
  final ItineraireService _itineraires;
  final TrajetService _trajets;
  final DateTime Function() _horloge;

  /// Heures de début de cours proposées pour arriver au campus.
  static const debutsDeCours = <Heure>[
    (heure: 7, minute: 45),
    (heure: 8, minute: 0),
    (heure: 8, minute: 30),
    (heure: 10, minute: 15),
    (heure: 13, minute: 45),
    (heure: 14, minute: 0),
  ];

  /// Heures de fin de cours proposées pour partir du campus.
  static const finsDeCours = <Heure>[
    (heure: 12, minute: 0),
    (heure: 12, minute: 15),
    (heure: 15, minute: 45),
    (heure: 17, minute: 15),
    (heure: 17, minute: 45),
    (heure: 18, minute: 30),
  ];

  /// Marge pour les bouchons : OSRM donne une durée sans circulation.
  /// Hors heures de pointe : 5 min. Aux heures de pointe : 10 min plus
  /// 20 % de la durée du trajet.
  static const margeHorsPointe = 5;
  static const margePointeFixe = 10;
  static const margePointePourcent = 20;

  /// Heures de pointe (en minutes depuis minuit) : 7 h 15 à 9 h et
  /// 16 h 30 à 18 h 30.
  static const heuresDePointe = [(435, 540), (990, 1110)];

  /// Le conducteur peut décaler le départ conseillé, par pas de 5 min.
  static const pasAjustement = 5;
  static const ajustementMax = 60;

  static bool estHeureDePointe(DateTime heure) {
    final minutes = heure.hour * 60 + heure.minute;
    return heuresDePointe.any((p) => minutes >= p.$1 && minutes <= p.$2);
  }

  /// Marge en minutes pour un trajet de [duree] minutes autour de [heure].
  static int margePour(DateTime heure, int duree) => estHeureDePointe(heure)
      ? margePointeFixe + (duree * margePointePourcent / 100).round()
      : margeHorsPointe;

  /// Places proposées par défaut, si le véhicule en a assez (maquette 27).
  static const placesParDefaut = 3;

  /// Places d'un véhicule dont le nombre n'est pas renseigné (conducteur
  /// compris).
  static const placesVehiculeParDefaut = 5;

  /// Champs du récapitulatif, où s'affichent les erreurs du serveur.
  static const champDepart = 'depart';
  static const champPoints = 'points';
  static const champAjustement = 'ajustement';
  static String champPoint(int index) => 'point-$index';

  /// Même limite que l'API (5 points de rendez-vous par trajet).
  static const pointsMax = 5;
  static const champArrivee = 'arrivee';
  static const champDate = 'date_heure_depart';
  static const champVehicule = 'vehicule';
  static const champPlaces = 'places';

  ChargementPublication _chargement = ChargementPublication.chargement;
  String? _erreurChargement;
  List<Vehicule> _vehicules = const [];

  EtapePublication _etape = EtapePublication.depart;
  Adresse? _depart;
  final List<PointPublication> _points = [];
  Adresse? _arrivee;
  int _formulaire = 0;
  late DateTime _date = _aujourdHui;
  Heure? _heure;
  Vehicule? _vehicule;
  int _places = placesParDefaut;

  Itineraire? _itineraire;
  int? _dureeMinutes;
  int _ajustement = 0;
  bool _dureeEnCours = false;
  bool _calculEnCours = false;
  String? _erreurCalcul;

  bool _envoiEnCours = false;
  Map<String, String> _erreurs = {};
  String? _refus;
  String? _erreurGenerale;
  int? _idTrajetPublie;

  ChargementPublication get chargement => _chargement;
  String? get erreurChargement => _erreurChargement;
  List<Vehicule> get vehicules => _vehicules;
  bool get estConducteur => _vehicules.isNotEmpty;

  EtapePublication get etape => _etape;
  Adresse? get depart => _depart;
  List<PointPublication> get points => List.unmodifiable(_points);
  bool get peutAjouterPoint => _points.length < pointsMax;

  /// Adresses des points choisis, dans l'ordre de passage.
  List<Adresse> get adressesPoints => [for (final p in _points) ?p.adresse];
  Adresse? get arrivee => _arrivee;

  /// Change à chaque formulaire vidé : les champs d'adresse repartent à zéro.
  int get formulaire => _formulaire;
  DateTime get date => _date;
  Heure? get heure => _heure;
  Vehicule? get vehicule => _vehicule;
  int get places => _places;
  Itineraire? get itineraire => _itineraire;
  bool get calculEnCours => _calculEnCours;
  String? get erreurCalcul => _erreurCalcul;
  bool get envoiEnCours => _envoiEnCours;

  /// A5 : publication refusée (créneau pris ou 4 trajets le même jour).
  String? get refus => _refus;
  String? get erreurGenerale => _erreurGenerale;
  int? get idTrajetPublie => _idTrajetPublie;

  /// Message à afficher sous un champ (null si aucun).
  String? erreur(String champ) => _erreurs[champ];

  /// Numéro de l'étape du formulaire (1 à 5), null après.
  int? get numeroEtape => _etape.index < EtapePublication.verification.index
      ? _etape.index + 1
      : null;

  static const nombreEtapes = 5;

  DateTime get _aujourdHui {
    final maintenant = _horloge();
    return DateTime(maintenant.year, maintenant.month, maintenant.day);
  }

  DateTime get premierJour => _aujourdHui;

  /// On peut publier jusqu'à 3 mois à l'avance dans le calendrier.
  DateTime get dernierJour =>
      DateTime(_aujourdHui.year, _aujourdHui.month + 3, _aujourdHui.day);

  ModeHeure get modeHeure {
    if (_arrivee?.estCampus ?? false) return ModeHeure.arriveeCampus;
    if (_depart?.estCampus ?? false) return ModeHeure.departCampus;
    return ModeHeure.depart;
  }

  /// Heures proposées à l'étape Heure (aucune hors campus).
  List<Heure> get heuresFrequentes => switch (modeHeure) {
    ModeHeure.arriveeCampus => debutsDeCours,
    ModeHeure.departCampus => finsDeCours,
    ModeHeure.depart => const [],
  };

  /// Durée du trajet en minutes (sans heure), pour calculer le départ quand
  /// le conducteur vise une heure d'arrivée. Null tant qu'elle n'est pas
  /// connue.
  int? get dureeMinutes => _dureeMinutes;
  bool get dureeEnCours => _dureeEnCours;

  /// Heure choisie à l'étape Heure, le jour choisi.
  DateTime? get heureChoisie {
    final h = _heure;
    if (h == null) return null;
    return DateTime(_date.year, _date.month, _date.day, h.heure, h.minute);
  }

  /// Marge pour les bouchons autour de l'heure choisie (null si la durée
  /// n'est pas encore connue).
  int? get marge {
    final choisie = heureChoisie;
    final duree = _dureeMinutes;
    if (choisie == null || duree == null) return null;
    return margePour(choisie, duree);
  }

  bool get heureDePointe {
    final choisie = heureChoisie;
    return choisie != null && estHeureDePointe(choisie);
  }

  /// Décalage du départ conseillé choisi par le conducteur, en minutes
  /// (négatif : partir plus tôt).
  int get ajustement => _ajustement;

  /// Date et heure de départ, heure locale du téléphone. Vers un campus :
  /// heure d'arrivée moins la durée du trajet et la marge, plus l'ajustement
  /// du conducteur.
  DateTime? get dateHeureDepart {
    final choisie = heureChoisie;
    if (choisie == null) return null;
    if (modeHeure != ModeHeure.arriveeCampus) return choisie;
    final duree = _dureeMinutes;
    final marge = this.marge;
    if (duree == null || marge == null) return null;
    return choisie.subtract(Duration(minutes: duree + marge - _ajustement));
  }

  /// Vers un campus : départ conseillé par l'appli, sans le décalage choisi
  /// par le conducteur (il ne bouge pas avec les boutons).
  DateTime? get departConseille {
    final depart = dateHeureDepart;
    if (depart == null || modeHeure != ModeHeure.arriveeCampus) return null;
    return depart.subtract(Duration(minutes: _ajustement));
  }

  /// Vers un campus : arrivée sans bouchons avec le départ choisi.
  DateTime? get arriveeSansBouchons {
    final depart = dateHeureDepart;
    final duree = _dureeMinutes;
    if (depart == null || duree == null) return null;
    return depart.add(Duration(minutes: duree));
  }

  /// Minutes entre une arrivée et le début du cours (négatif : en retard).
  int? minutesAvantCours(DateTime? arrivee) {
    final cours = heureChoisie;
    if (cours == null || arrivee == null) return null;
    return cours.difference(arrivee).inMinutes;
  }

  /// Depuis un campus : arrivée estimée, bouchons compris. Vers un campus :
  /// arrivée au plus tard avec le départ choisi.
  DateTime? get arriveeEstimee {
    final depart = dateHeureDepart;
    final duree = _dureeMinutes;
    final marge = this.marge;
    if (depart == null || duree == null || marge == null) return null;
    return depart.add(Duration(minutes: duree + marge));
  }

  /// Vers un campus, on ne peut pas partir plus tard que l'heure qui fait
  /// arriver pile à l'heure sans bouchons.
  bool get peutPartirPlusTard {
    final marge = this.marge;
    return marge != null && _ajustement + pasAjustement <= marge;
  }

  bool get peutPartirPlusTot => _ajustement - pasAjustement >= -ajustementMax;

  void partirPlusTot() {
    if (!peutPartirPlusTot) return;
    _changer(champAjustement, () => _ajustement -= pasAjustement);
  }

  void partirPlusTard() {
    if (!peutPartirPlusTard) return;
    _changer(champAjustement, () => _ajustement += pasAjustement);
  }

  /// Places proposées au plus : celles du véhicule moins le conducteur.
  int get placesMax {
    final total = _vehicule?.nbPlaces ?? placesVehiculeParDefaut;
    return total - 1 < 1 ? 1 : total - 1;
  }

  /// Vrai si l'utilisateur a commencé à remplir le formulaire (A3).
  bool get aUneSaisie =>
      _depart != null ||
      adressesPoints.isNotEmpty ||
      _arrivee != null ||
      _heure != null;

  /// Charge les véhicules du membre.
  Future<void> charger() async {
    _chargement = ChargementPublication.chargement;
    _erreurChargement = null;
    notifyListeners();

    try {
      final Profil profil = await _profils.fetchMe();
      _vehicules = List.unmodifiable(profil.vehicules);
      // garde le véhicule choisi s'il existe encore (ex. retour de
      // « Devenir conducteur »)
      final plaque = _vehicule?.plaqueImmatriculation;
      _choisirVehicule(
        _vehicules
                .where((v) => v.plaqueImmatriculation == plaque)
                .firstOrNull ??
            _vehicules.firstOrNull,
      );
      _chargement = ChargementPublication.pret;
    } on ApiException catch (e) {
      _erreurChargement = e.message;
      _chargement = ChargementPublication.erreur;
    } catch (_) {
      _erreurChargement = 'Réponse inattendue du serveur.';
      _chargement = ChargementPublication.erreur;
    }
    notifyListeners();
  }

  /// Reçoit null quand l'utilisateur modifie le texte du champ.
  void choisirDepart(Adresse? adresse) =>
      _changer(champDepart, () => _depart = adresse);

  void ajouterPoint() {
    if (!peutAjouterPoint) return;
    _changer(champPoints, () => _points.add(PointPublication()));
  }

  void changerPoint(PointPublication point, Adresse? adresse) => _changer(
    champPoint(_points.indexOf(point)),
    () => point.adresse = adresse,
  );

  void retirerPoint(PointPublication point) => _changer(champPoints, () {
    _points.remove(point);
    // les erreurs suivent le numero du point : elles ne sont plus a jour
    _erreurs.removeWhere((champ, _) => champ.startsWith('point-'));
  });

  void choisirArrivee(Adresse? adresse) =>
      _changer(champArrivee, () => _arrivee = adresse);

  void choisirDate(DateTime jour) => _changer(
    champDate,
    () => _date = DateTime(jour.year, jour.month, jour.day),
  );

  void choisirHeure(Heure heure) => _changer(champDate, () => _heure = heure);

  void choisirVehicule(Vehicule vehicule) =>
      _changer(champVehicule, () => _choisirVehicule(vehicule));

  void _choisirVehicule(Vehicule? vehicule) {
    _vehicule = vehicule;
    _places = _places.clamp(1, placesMax);
    if (_places < placesParDefaut && placesMax >= placesParDefaut) {
      _places = placesParDefaut;
    }
  }

  void ajouterPlace() =>
      _changer(champPlaces, () => _places = (_places + 1).clamp(1, placesMax));

  void retirerPlace() =>
      _changer(champPlaces, () => _places = (_places - 1).clamp(1, placesMax));

  void _changer(String champ, VoidCallback affecter) {
    final mode = modeHeure;
    affecter();
    _erreurs.remove(champ);
    if (champ == champDepart ||
        champ == champArrivee ||
        champ == champPoints ||
        champ.startsWith('point-')) {
      // un lieu change : la duree du trajet est a recalculer
      _dureeMinutes = null;
    }
    // l'heure choisie n'a plus le meme sens (arrivee ou depart)
    if (modeHeure != mode) _heure = null;
    // le depart conseille est recalcule : le decalage repart de zero
    if (champ != champAjustement) _ajustement = 0;
    // une donnée change : l'itinéraire et le refus éventuel ne valent plus
    _itineraire = null;
    _refus = null;
    _erreurGenerale = null;
    notifyListeners();
  }

  /// Bouton du bas de chaque étape : vérifie l'étape puis passe à la suivante.
  void valider() {
    final erreur = switch (_etape) {
      EtapePublication.depart => _verifierDepart(),
      EtapePublication.destination => _verifierDestination(),
      EtapePublication.date => null,
      EtapePublication.heure => _verifierHeure(),
      EtapePublication.places =>
        _vehicule == null
            ? (champVehicule, 'Choisissez un de vos véhicules.')
            : null,
      _ => null,
    };

    if (erreur != null) {
      _erreurs[erreur.$1] = erreur.$2;
      notifyListeners();
      return;
    }

    _etape = EtapePublication.values[_etape.index + 1];
    notifyListeners();
    if (_etape == EtapePublication.date) _chargerDuree();
    if (_etape == EtapePublication.verification) calculer();
  }

  (String, String)? _verifierDepart() {
    if (_depart == null) {
      return (champDepart, 'Choisissez une adresse de départ.');
    }
    for (final (i, point) in _points.indexed) {
      if (point.adresse == null) {
        return (
          champPoint(i),
          'Choisissez une adresse dans les suggestions ou retirez ce point.',
        );
      }
    }
    return null;
  }

  (String, String)? _verifierDestination() {
    final arrivee = _arrivee;
    if (arrivee == null) {
      return (champArrivee, 'Choisissez une adresse de destination.');
    }
    final depart = _depart;
    if (depart != null &&
        arrivee.latitude == depart.latitude &&
        arrivee.longitude == depart.longitude) {
      return (champArrivee, "L'arrivée doit être différente du départ.");
    }
    return null;
  }

  /// Durée du trajet, sans heure, pour l'étape Heure (vers un campus).
  Future<void> _chargerDuree() async {
    final depart = _depart;
    final arrivee = _arrivee;
    if (modeHeure == ModeHeure.depart ||
        _dureeMinutes != null ||
        _dureeEnCours ||
        depart == null ||
        arrivee == null) {
      return;
    }
    _dureeEnCours = true;
    notifyListeners();
    try {
      final itineraire = await _itineraires.calculer(
        depart: depart.position,
        arrivee: arrivee.position,
        pointsRendezVous: [for (final a in adressesPoints) a.position],
      );
      _dureeMinutes = itineraire.dureeMinutes;
    } catch (_) {
      // l'etape Heure le signale et relance le calcul
    }
    _dureeEnCours = false;
    notifyListeners();
  }

  /// A1 : pas de date ni d'heure déjà passées.
  (String, String)? _verifierHeure() {
    if (_heure == null) {
      return (
        champDate,
        modeHeure == ModeHeure.arriveeCampus
            ? "Choisissez une heure d'arrivée."
            : 'Choisissez une heure de départ.',
      );
    }
    final depart = dateHeureDepart;
    if (depart == null) {
      // duree du trajet pas encore connue
      _chargerDuree();
      return (
        champDate,
        'Calcul de la durée du trajet impossible pour le moment, '
            'réessayez dans un instant.',
      );
    }
    if (!depart.isAfter(_horloge())) {
      return (
        champDate,
        modeHeure == ModeHeure.arriveeCampus
            ? 'Pour arriver à cette heure, il faudrait déjà être parti.'
            : "L'heure de départ est déjà passée.",
      );
    }
    return null;
  }

  /// Retour à l'étape précédente (flèche ou bouton retour du téléphone).
  /// Renvoie false sur la première étape et après la publication.
  bool retour() {
    if (_etape == EtapePublication.depart ||
        _etape == EtapePublication.publie) {
      return false;
    }
    _etape = EtapePublication.values[_etape.index - 1];
    // la vérification se refait toute seule : on revient avant elle
    if (_etape == EtapePublication.verification) {
      _etape = EtapePublication.places;
    }
    _refus = null;
    _erreurGenerale = null;
    notifyListeners();
    return true;
  }

  /// A5 : « Modifier l'heure de départ » depuis le refus.
  void modifierHeure() {
    _etape = EtapePublication.heure;
    _refus = null;
    notifyListeners();
  }

  /// Aperçu de l'itinéraire avec OSRM (maquette 28), rien n'est enregistré.
  Future<void> calculer() async {
    final depart = _depart;
    final arrivee = _arrivee;
    if (depart == null || arrivee == null) return;

    _calculEnCours = true;
    _erreurCalcul = null;
    _itineraire = null;
    notifyListeners();

    try {
      _itineraire = await _itineraires.calculer(
        depart: depart.position,
        arrivee: arrivee.position,
        pointsRendezVous: [for (final a in adressesPoints) a.position],
        dateHeureDepart: dateHeureDepart,
      );
    } on ValidationException catch (e) {
      // aucune route entre les adresses (clé « itineraire »)
      _erreurCalcul = e.erreurs['itineraire'] ?? e.message;
    } on ApiException catch (e) {
      // 503 : service d'itinéraire indisponible (E1)
      _erreurCalcul = e.message;
    } catch (_) {
      _erreurCalcul = 'Réponse inattendue du serveur.';
    }
    _calculEnCours = false;
    notifyListeners();
  }

  /// Après la vérification : validation par le conducteur (maquette 29).
  void voirRecapitulatif() {
    if (_itineraire == null) return;
    _etape = EtapePublication.recapitulatif;
    notifyListeners();
  }

  /// Envoie le trajet. Renvoie true s'il a été publié.
  Future<bool> publier() async {
    final depart = _depart;
    final arrivee = _arrivee;
    final dateHeure = dateHeureDepart;
    final vehicule = _vehicule;
    if (_envoiEnCours ||
        depart == null ||
        arrivee == null ||
        dateHeure == null ||
        vehicule == null) {
      return false;
    }

    _envoiEnCours = true;
    _erreurs = {};
    _refus = null;
    _erreurGenerale = null;
    notifyListeners();

    try {
      _idTrajetPublie = await _trajets.publier(
        depart: depart,
        arrivee: arrivee,
        dateHeureDepart: dateHeure,
        plaque: vehicule.plaqueImmatriculation,
        nbPlaces: _places,
        pointsRendezVous: adressesPoints,
      );
      _etape = EtapePublication.publie;
      return true;
    } on ValidationException catch (e) {
      // 422 : chaque message sous sa ligne du récapitulatif (A2)
      for (final MapEntry(key: cle, value: message) in e.erreurs.entries) {
        final champ = _champDe(cle);
        if (champ == null) {
          _erreurGenerale ??= message;
        } else {
          _erreurs.putIfAbsent(champ, () => message);
        }
      }
      if (_erreurs.isEmpty) _erreurGenerale ??= e.message;
      return false;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        _refus = e.message;
      } else {
        _erreurGenerale = e.message;
      }
      return false;
    } finally {
      _envoiEnCours = false;
      notifyListeners();
    }
  }

  /// Champ du récapitulatif correspondant à une clé d'erreur de l'API.
  static String? _champDe(String cle) {
    final point = RegExp(r'^points_rendez_vous\.(\d+)\.').firstMatch(cle);
    if (point != null) return champPoint(int.parse(point.group(1)!));
    if (cle == 'points_rendez_vous') return champPoints;
    if (cle.endsWith('_depart') && cle != champDate) return champDepart;
    if (cle.endsWith('_arrivee')) return champArrivee;
    return switch (cle) {
      champDate => champDate,
      'plaque_immatriculation' => champVehicule,
      'nb_places_passagers_proposees' => champPlaces,
      _ => null,
    };
  }

  /// A3 « Annuler », ou nouveau trajet après une publication : formulaire
  /// vide, retour à la première étape.
  void recommencer() {
    _etape = EtapePublication.depart;
    _formulaire++;
    _depart = null;
    _points.clear();
    _arrivee = null;
    _date = _aujourdHui;
    _heure = null;
    _dureeMinutes = null;
    _ajustement = 0;
    _places = placesParDefaut;
    _choisirVehicule(_vehicules.firstOrNull);
    _itineraire = null;
    _erreurCalcul = null;
    _erreurs = {};
    _refus = null;
    _erreurGenerale = null;
    _idTrajetPublie = null;
    notifyListeners();
  }
}
