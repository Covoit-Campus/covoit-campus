import 'package:flutter/foundation.dart';

import '../services/api_client.dart';
import '../services/vehicule_service.dart';

/// Règles de saisie, identiques à AjouterVoitureRequest (backend, TS16).
abstract final class ReglesVehicule {
  static const marqueMax = 50;
  static const modeleMax = 100;
  static const photoMaxOctets = 5 * 1024 * 1024; // 5 Mo

  /// Une voiture particulière a 9 places au maximum, conducteur compris.
  static const places = [2, 3, 4, 5, 6, 7, 8, 9];
  static const vignettes = [0, 1, 2, 3, 4, 5];

  static const couleurs = [
    'Blanc',
    'Noir',
    'Gris',
    'Argent',
    'Bleu',
    'Rouge',
    'Vert',
    'Jaune',
    'Orange',
    'Marron',
    'Beige',
    'Violet',
    'Autre',
  ];

  /// Suggestions : une autre marque peut être saisie librement.
  static const marques = [
    'Alfa Romeo',
    'Audi',
    'BMW',
    'Citroën',
    'Cupra',
    'Dacia',
    'DS',
    'Fiat',
    'Ford',
    'Honda',
    'Hyundai',
    'Jeep',
    'Kia',
    'Mazda',
    'Mercedes-Benz',
    'MG',
    'Mini',
    'Nissan',
    'Opel',
    'Peugeot',
    'Renault',
    'Seat',
    'Skoda',
    'Suzuki',
    'Tesla',
    'Toyota',
    'Volkswagen',
    'Volvo',
  ];

  static final _plaque = RegExp(r'^[A-Z]{2}-\d{3}-[A-Z]{2}$');
  static final _annee = RegExp(r'^[1-9]\d{3}$');

  static const messagePlaque =
      "La plaque d'immatriculation doit être au format AB-123-CD.";
  static const messageAnnee =
      "L'année doit être écrite sur 4 chiffres (ex : 2018).";
  static const messagePhoto = 'La photo ne doit pas dépasser 5 Mo.';

  static String? verifierMarque(String v) => _texte(v, 'La marque', marqueMax);
  static String? verifierModele(String v) => _texte(v, 'Le modèle', modeleMax);

  static String? _texte(String valeur, String nom, int max) {
    final v = valeur.trim();
    if (v.isEmpty) return '$nom est obligatoire.';
    if (v.length > max) return '$nom ne doit pas dépasser $max caractères.';
    return null;
  }

  static String? verifierPlaque(String valeur) {
    final v = valeur.trim();
    if (v.isEmpty) return "La plaque d'immatriculation est obligatoire.";
    return _plaque.hasMatch(v) ? null : messagePlaque;
  }

  static String? verifierAnnee(String valeur) {
    final v = valeur.trim();
    return v.isEmpty || _annee.hasMatch(v) ? null : messageAnnee;
  }
}

/// Formulaire « Ajouter un véhicule » (maquette 109, TS17).
class AjouterVehiculeViewModel extends ChangeNotifier {
  AjouterVehiculeViewModel(this._service);

  final VehiculeService _service;

  /// Champs du formulaire dans l'ordre de l'écran, nommés comme dans l'API.
  static const champs = [
    'marque',
    'modele',
    'annee',
    'couleur',
    'plaque_immatriculation',
    'nb_places',
    'vignette_critair',
    'photo',
  ];

  String _marque = '';
  String _modele = '';
  String _annee = '';
  String? _couleur;
  String _plaque = '';
  int? _nbPlaces;
  int? _vignette;
  List<int>? _photoOctets;
  String? _photoNom;

  bool _envoiEnCours = false;
  Map<String, String> _erreurs = {};
  String? _erreurGenerale;
  String? _plaqueAjoutee;

  String? get couleur => _couleur;
  int? get nbPlaces => _nbPlaces;
  int? get vignette => _vignette;
  List<int>? get photoOctets => _photoOctets;
  bool get envoiEnCours => _envoiEnCours;
  String? get erreurGenerale => _erreurGenerale;

  /// Plaque du véhicule une fois enregistré, null avant.
  String? get plaqueAjoutee => _plaqueAjoutee;

  /// Message d'erreur à afficher sous un champ (null si aucun).
  String? erreur(String champ) => _erreurs[champ];

  /// Premier champ en erreur, pour le rendre visible.
  String? get premierChampEnErreur =>
      champs.where(_erreurs.containsKey).firstOrNull;

  /// Vrai si l'utilisateur a saisi quelque chose (pour « Annuler », A1).
  bool get aUneSaisie =>
      [_marque, _modele, _annee, _plaque].any((v) => v.isNotEmpty) ||
      _couleur != null ||
      _nbPlaces != null ||
      _vignette != null ||
      _photoOctets != null;

  void changerMarque(String v) => _changer('marque', () => _marque = v);
  void changerModele(String v) => _changer('modele', () => _modele = v);
  void changerAnnee(String v) => _changer('annee', () => _annee = v);
  void changerCouleur(String? v) => _changer('couleur', () => _couleur = v);
  void changerPlaque(String v) =>
      _changer('plaque_immatriculation', () => _plaque = v);
  void changerPlaces(int? v) => _changer('nb_places', () => _nbPlaces = v);
  void changerVignette(int? v) =>
      _changer('vignette_critair', () => _vignette = v);

  void _changer(String champ, VoidCallback affecter) {
    affecter();
    _erreurs.remove(champ);
    notifyListeners();
  }

  void choisirPhoto(List<int> octets, String nom) {
    if (octets.length > ReglesVehicule.photoMaxOctets) {
      _erreurs['photo'] = ReglesVehicule.messagePhoto;
    } else {
      _photoOctets = octets;
      _photoNom = nom;
      _erreurs.remove('photo');
    }
    notifyListeners();
  }

  void retirerPhoto() => _changer('photo', () {
    _photoOctets = null;
    _photoNom = null;
  });

  /// Vérification côté application, avant tout appel au serveur.
  bool _verifier() {
    _erreurs = {
      'marque': ?ReglesVehicule.verifierMarque(_marque),
      'modele': ?ReglesVehicule.verifierModele(_modele),
      'annee': ?ReglesVehicule.verifierAnnee(_annee),
      if (_couleur == null) 'couleur': 'La couleur est obligatoire.',
      'plaque_immatriculation': ?ReglesVehicule.verifierPlaque(_plaque),
      if (_nbPlaces == null)
        'nb_places': 'Le nombre de places est obligatoire.',
    };
    return _erreurs.isEmpty;
  }

  /// Renvoie true si le véhicule a été enregistré.
  Future<bool> enregistrer() async {
    if (_envoiEnCours) return false;
    _erreurGenerale = null;
    if (!_verifier()) {
      notifyListeners();
      return false;
    }

    _envoiEnCours = true;
    notifyListeners();

    try {
      final vehicule = await _service.ajouter(
        plaque: _plaque.trim(),
        marque: _marque.trim(),
        modele: _modele.trim(),
        couleur: _couleur!,
        nbPlaces: _nbPlaces!,
        annee: int.tryParse(_annee.trim()),
        vignetteCritair: _vignette,
        photoOctets: _photoOctets,
        photoNom: _photoNom,
      );
      _plaqueAjoutee = vehicule.plaqueImmatriculation;
      return true;
    } on ValidationException catch (e) {
      // 422 : chaque message sous son champ ; les autres en message général.
      for (final MapEntry(key: champ, value: message) in e.erreurs.entries) {
        if (champs.contains(champ)) {
          _erreurs[champ] = message;
        } else {
          _erreurGenerale ??= message;
        }
      }
      if (_erreurs.isEmpty) _erreurGenerale ??= e.message;
      return false;
    } on ApiException catch (e) {
      // 409 : plaque déjà enregistrée (A3), à corriger dans son champ.
      if (e.statusCode == 409) {
        _erreurs['plaque_immatriculation'] = e.message;
      } else {
        _erreurGenerale = e.message;
      }
      return false;
    } finally {
      _envoiEnCours = false;
      notifyListeners();
    }
  }
}
