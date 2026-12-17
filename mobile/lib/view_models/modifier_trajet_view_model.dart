import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../models/adresse.dart';
import '../models/itineraire.dart';
import '../models/trajet_detail.dart';
import '../models/vehicule.dart';
import '../services/api_client.dart';
import '../services/itineraire_service.dart';
import '../services/profil_service.dart';
import '../services/trajet_service.dart';

/// Point de rendez-vous dans le formulaire.
class PointSaisi {
  PointSaisi({this.id, this.adresse}) : initiale = adresse;

  /// Null pour un point ajouté. Renvoyé à l'API pour garder le point, et les
  /// passagers qui y montent.
  final int? id;
  final Adresse? initiale;

  /// Null tant qu'aucune suggestion n'est choisie.
  Adresse? adresse;
}

/// Formulaire « Modifier le trajet » (TS28, maquette 35, scénario 3.5.10).
class ModifierTrajetViewModel extends ChangeNotifier {
  ModifierTrajetViewModel(
    this._trajets,
    this._profils,
    this._itineraires,
    this.trajetInitial,
  ) : departInitial = _adresse(trajetInitial.depart),
      arriveeInitiale = _adresse(trajetInitial.arrivee),
      _dateHeure = trajetInitial.dateHeureDepart,
      _places = trajetInitial.placesProposees,
      _plaque = trajetInitial.voiture.plaque {
    _depart = departInitial;
    _arrivee = arriveeInitiale;
    _pointsInitiaux = [
      for (final p in trajetInitial.pointsRendezVous)
        PointSaisi(
          id: p.id,
          adresse: Adresse(
            libelle: p.adresse,
            ville: '',
            latitude: p.position.latitude,
            longitude: p.position.longitude,
          ),
        ),
    ];
    _points = [..._pointsInitiaux];
  }

  static const champDepart = 'depart';
  static const champArrivee = 'arrivee';
  static const champDate = 'date';
  static const champHeure = 'heure';
  static const champPlaces = 'nb_places_passagers_proposees';
  static const champVehicule = 'plaque_immatriculation';
  static String champPoint(int index) => 'point-$index';

  static const messageSuggestion =
      'Choisissez une adresse dans les suggestions.';
  static const messageDatePassee =
      "La date et l'heure de départ sont déjà passées.";
  static const messageChamps = 'Corrigez les champs signalés en rouge.';

  final TrajetService _trajets;
  final ProfilService _profils;
  final ItineraireService _itineraires;

  /// Trajet reçu de l'écran de détail : sert à pré-remplir le formulaire.
  final TrajetDetail trajetInitial;
  final Adresse departInitial;
  final Adresse arriveeInitiale;

  Adresse? _depart;
  Adresse? _arrivee;
  late final List<PointSaisi> _pointsInitiaux;
  late List<PointSaisi> _points;
  DateTime _dateHeure;
  int _places;
  String? _plaque;
  List<Vehicule> _vehicules = const [];
  bool _erreurVehicules = false;

  Itineraire? _apercu;
  bool _apercuEnCours = false;
  String? _erreurApercu;

  /// Numéro du dernier aperçu demandé : une réponse en retard est ignorée.
  int _demande = 0;

  bool _envoiEnCours = false;
  Map<String, String> _erreurs = {};
  String? _erreurGenerale;
  TrajetDetail? _trajetMisAJour;
  bool _ferme = false;

  Adresse? get depart => _depart;
  Adresse? get arrivee => _arrivee;
  List<PointSaisi> get points => List.unmodifiable(_points);
  DateTime get dateHeure => _dateHeure;
  int get places => _places;
  String? get plaque => _plaque;

  /// Véhicules du conducteur, vide pendant le chargement ou après un échec.
  List<Vehicule> get vehicules => _vehicules;
  bool get erreurVehicules => _erreurVehicules;

  /// Nouvel itinéraire, null si aucun lieu n'a changé.
  Itineraire? get apercu => _apercu;
  bool get apercuEnCours => _apercuEnCours;
  String? get erreurApercu => _erreurApercu;

  bool get envoiEnCours => _envoiEnCours;
  String? get erreurGenerale => _erreurGenerale;
  TrajetDetail? get trajetMisAJour => _trajetMisAJour;

  /// Message à afficher sous un champ (null si aucun).
  String? erreur(String champ) => _erreurs[champ];

  bool get dateModifiee =>
      !_memeJour(_dateHeure, trajetInitial.dateHeureDepart);
  bool get heureModifiee =>
      _dateHeure.hour != trajetInitial.dateHeureDepart.hour ||
      _dateHeure.minute != trajetInitial.dateHeureDepart.minute;
  bool get placesModifiees => _places != trajetInitial.placesProposees;

  bool get _departModifie => !identical(_depart, departInitial);
  bool get _arriveeModifiee => !identical(_arrivee, arriveeInitiale);
  bool get _pointsModifies =>
      !listEquals(_points, _pointsInitiaux) ||
      _points.any((p) => !identical(p.adresse, p.initiale));
  bool get _lieuxModifies =>
      _departModifie || _arriveeModifiee || _pointsModifies;

  /// Vrai si l'utilisateur a changé quelque chose (pour « Annuler », A1).
  bool get aDesModifications =>
      _lieuxModifies ||
      dateModifiee ||
      heureModifiee ||
      placesModifiees ||
      _plaque != trajetInitial.voiture.plaque;

  /// Places proposables : celles de la voiture, sans le conducteur.
  int get placesMax {
    final places =
        _vehicules
            .where((v) => v.plaqueImmatriculation == _plaque)
            .firstOrNull
            ?.nbPlaces ??
        (_plaque == trajetInitial.voiture.plaque
            ? trajetInitial.voiture.nbPlaces
            : null);
    // Voiture inconnue : le serveur vérifiera.
    return places == null ? _places : (places > 1 ? places - 1 : 1);
  }

  /// Charge les véhicules. Un échec laisse celui du trajet.
  Future<void> chargerVehicules() async {
    _erreurVehicules = false;
    try {
      _vehicules = (await _profils.fetchMe()).vehicules;
    } catch (_) {
      _erreurVehicules = true;
    }
    _notifier();
  }

  void changerDepart(Adresse? adresse) {
    _depart = adresse;
    _lieuChange(champDepart);
  }

  void changerArrivee(Adresse? adresse) {
    _arrivee = adresse;
    _lieuChange(champArrivee);
  }

  void changerPoint(PointSaisi point, Adresse? adresse) {
    point.adresse = adresse;
    _lieuChange(champPoint(_points.indexOf(point)));
  }

  void ajouterPoint() {
    _points.add(PointSaisi());
    notifyListeners();
  }

  void retirerPoint(PointSaisi point) {
    _points.remove(point);
    // Les erreurs suivent le numéro du point : elles ne sont plus à jour.
    _erreurs.removeWhere((champ, _) => champ.startsWith('point-'));
    _lieuChange();
  }

  void changerDate(DateTime jour) => _changerDateHeure(
    DateTime(
      jour.year,
      jour.month,
      jour.day,
      _dateHeure.hour,
      _dateHeure.minute,
    ),
  );

  void changerHeure(int heure, int minute) => _changerDateHeure(
    DateTime(_dateHeure.year, _dateHeure.month, _dateHeure.day, heure, minute),
  );

  void _changerDateHeure(DateTime valeur) {
    _dateHeure = valeur;
    _effacerErreur(champDate);
    _effacerErreur(champHeure);
    notifyListeners();
  }

  void changerPlaces(int? valeur) {
    if (valeur == null) return;
    _places = valeur;
    _effacerErreur(champPlaces);
    notifyListeners();
  }

  void changerVehicule(String? plaque) {
    if (plaque == null) return;
    _plaque = plaque;
    _effacerErreur(champVehicule);
    _effacerErreur(champPlaces);
    // Voiture plus petite : on propose toutes ses places.
    if (_places > placesMax) _places = placesMax;
    notifyListeners();
  }

  void _effacerErreur(String champ) {
    _erreurs.remove(champ);
    _erreurGenerale = null;
  }

  void _lieuChange([String? champ]) {
    if (champ != null) _effacerErreur(champ);
    notifyListeners();
    calculerApercu();
  }

  /// Aperçu de l'itinéraire (TS22), demandé quand tous les lieux sont choisis.
  /// L'heure n'y change rien : pas de nouvel appel pour elle (écoconception).
  Future<void> calculerApercu() async {
    final demande = ++_demande;
    final depart = _depart;
    final arrivee = _arrivee;
    _apercu = null;
    _erreurApercu = null;
    _apercuEnCours = false;

    if (!_lieuxModifies ||
        depart == null ||
        arrivee == null ||
        _points.any((p) => p.adresse == null)) {
      _notifier();
      return;
    }

    _apercuEnCours = true;
    _notifier();
    Itineraire? itineraire;
    String? erreur;
    try {
      itineraire = await _itineraires.calculer(
        depart: depart.position,
        arrivee: arrivee.position,
        pointsRendezVous: positionsPoints,
      );
    } on ValidationException catch (e) {
      erreur = e.erreurs.values.firstOrNull ?? e.message;
    } on ApiException catch (e) {
      erreur = e.message;
    } catch (_) {
      erreur = 'Réponse inattendue du serveur.';
    }
    if (demande != _demande) return;
    _apercu = itineraire;
    _erreurApercu = erreur;
    _apercuEnCours = false;
    _notifier();
  }

  List<LatLng> get positionsPoints => [
    for (final p in _points) ?p.adresse?.position,
  ];

  /// Vérification côté application, avant tout appel au serveur (A2, A3).
  bool _verifier() {
    final reservees = trajetInitial.placesReservees;
    _erreurs = {
      if (_depart == null) champDepart: messageSuggestion,
      if (_arrivee == null) champArrivee: messageSuggestion,
      for (final (i, p) in _points.indexed)
        if (p.adresse == null) champPoint(i): messageSuggestion,
      if (!_dateHeure.isAfter(DateTime.now()))
        _champDateHeure: messageDatePassee,
      if (_places < reservees)
        champPlaces: reservees > 1
            ? '$reservees places sont déjà réservées : vous ne pouvez pas en '
                  'proposer moins.'
            : '1 place est déjà réservée : vous ne pouvez pas en proposer '
                  'moins.',
    };
    return _erreurs.isEmpty;
  }

  /// Date passée : l'erreur va sous l'heure si le jour est aujourd'hui.
  String get _champDateHeure =>
      _memeJour(_dateHeure, DateTime.now()) ? champHeure : champDate;

  /// Seulement ce qui a changé. Un lieu s'envoie en entier (TS27).
  Map<String, Object?> _champs() => {
    if (dateModifiee || heureModifiee)
      // Le serveur travaille en UTC.
      'date_heure_depart': _dateHeure.toUtc().toIso8601String(),
    if (placesModifiees) 'nb_places_passagers_proposees': _places,
    if (_plaque != trajetInitial.voiture.plaque)
      'plaque_immatriculation': _plaque,
    if (_departModifie) ..._lieu('depart', _depart!),
    if (_arriveeModifiee) ..._lieu('arrivee', _arrivee!),
    if (_pointsModifies)
      'points_rendez_vous': [
        for (final p in _points)
          {
            'id_point_rdv': ?p.id,
            'adresse_point': p.adresse!.libelle,
            'latitude_point': p.adresse!.latitude,
            'longitude_point': p.adresse!.longitude,
          },
      ],
  };

  static Map<String, Object?> _lieu(String sens, Adresse adresse) => {
    'adresse_$sens': adresse.libelle,
    'ville_$sens': adresse.ville,
    'latitude_$sens': adresse.latitude,
    'longitude_$sens': adresse.longitude,
    'id_campus_$sens': adresse.idCampus,
  };

  /// Renvoie true si le trajet a été enregistré.
  Future<bool> enregistrer() async {
    if (_envoiEnCours) return false;
    _erreurGenerale = null;
    if (!_verifier()) {
      _erreurGenerale = messageChamps;
      notifyListeners();
      return false;
    }

    _envoiEnCours = true;
    notifyListeners();
    try {
      _trajetMisAJour = await _trajets.modifier(
        trajetInitial.idTrajet,
        _champs(),
      );
      return true;
    } on ValidationException catch (e) {
      _repartirErreurs(e);
    } on ApiException catch (e) {
      // Dont 409 : trajet annulé ou déjà parti (A4), créneau déjà pris.
      _erreurGenerale = e.message;
    } catch (_) {
      _erreurGenerale = 'Réponse inattendue du serveur.';
    } finally {
      _envoiEnCours = false;
      _notifier();
    }
    return false;
  }

  /// 422 : chaque message sous son champ, les autres en message général.
  void _repartirErreurs(ValidationException e) {
    _erreurs = {};
    String? autre;
    for (final MapEntry(:key, :value) in e.erreurs.entries) {
      final champ = _champAffiche(key);
      if (champ == null) {
        autre ??= value;
      } else {
        _erreurs.putIfAbsent(champ, () => value);
      }
    }
    _erreurGenerale = autre ?? (_erreurs.isEmpty ? e.message : messageChamps);
  }

  /// Champ du formulaire correspondant à un champ de l'API.
  String? _champAffiche(String cle) {
    final point = RegExp(r'^points_rendez_vous\.(\d+)\.').firstMatch(cle);
    if (point != null) return champPoint(int.parse(point.group(1)!));
    return switch (cle) {
      'date_heure_depart' => _champDateHeure,
      champPlaces => champPlaces,
      champVehicule => champVehicule,
      _ when cle.endsWith('_depart') => champDepart,
      _ when cle.endsWith('_arrivee') => champArrivee,
      _ => null,
    };
  }

  /// Le détail ne donne pas le numéro du campus. Il n'est pas nécessaire :
  /// un lieu inchangé n'est pas renvoyé.
  static Adresse _adresse(LieuTrajet lieu) => Adresse(
    libelle: lieu.campus == null ? lieu.adresse : lieu.nom,
    ville: lieu.ville,
    latitude: lieu.position.latitude,
    longitude: lieu.position.longitude,
  );

  static bool _memeJour(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _notifier() {
    if (!_ferme) notifyListeners();
  }

  @override
  void dispose() {
    _ferme = true;
    super.dispose();
  }
}
