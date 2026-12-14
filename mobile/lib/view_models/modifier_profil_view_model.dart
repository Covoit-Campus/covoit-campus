import 'package:flutter/foundation.dart';

import '../models/profil.dart';
import '../services/api_client.dart';
import '../services/profil_service.dart';

/// Règles de saisie, identiques à ModifierProfilRequest (backend, TS14).
abstract final class ReglesProfil {
  static const genres = ['Femme', 'Homme', 'Autre'];
  static const descriptionMax = 500;
  static const photoMaxOctets = 5 * 1024 * 1024; // 5 Mo

  // 06 12 34 56 78, 0612345678, 06.12.34.56.78, +33 6 12 34 56 78...
  static final formatTelephone = RegExp(
    r'^(?:0|\+33 ?)[1-9](?:[ .-]?\d{2}){4}$',
  );

  static const messageTelephone =
      'Le numéro de téléphone doit être un numéro français (ex : 06 12 34 56 78).';
  static const messageDescription =
      'La description ne doit pas dépasser $descriptionMax caractères.';
  static const messagePhoto = 'La photo ne doit pas dépasser 5 Mo.';

  static String? verifierTelephone(String valeur) {
    final v = valeur.trim();
    return v.isEmpty || formatTelephone.hasMatch(v) ? null : messageTelephone;
  }

  static String? verifierDescription(String valeur) =>
      valeur.trim().length > descriptionMax ? messageDescription : null;
}

/// Formulaire « Modifier le profil » (maquette 15, TS15).
class ModifierProfilViewModel extends ChangeNotifier {
  ModifierProfilViewModel(this._service, this.profilInitial)
    : _genre = profilInitial.genre,
      _telephone = profilInitial.telephone ?? '',
      _description = profilInitial.description ?? '';

  final ProfilService _service;

  /// Profil reçu de l'écran Profil : sert à pré-remplir le formulaire.
  final Profil profilInitial;

  static const _champsAffiches = {'genre', 'telephone', 'description', 'photo'};

  String? _genre;
  String _telephone;
  String _description;
  List<int>? _photoOctets;
  String? _photoNom;

  bool _envoiEnCours = false;
  Map<String, String> _erreurs = {};
  String? _erreurGenerale;
  Profil? _profilMisAJour;

  String? get genre => _genre;
  String get telephone => _telephone;
  String get description => _description;
  List<int>? get photoOctets => _photoOctets;
  bool get envoiEnCours => _envoiEnCours;
  String? get erreurGenerale => _erreurGenerale;
  Profil? get profilMisAJour => _profilMisAJour;

  /// Message d'erreur à afficher sous un champ (null si aucun).
  String? erreur(String champ) => _erreurs[champ];

  /// Vrai si l'utilisateur a changé quelque chose (pour « Annuler », A1).
  bool get aDesModifications =>
      _genre != profilInitial.genre ||
      _telephone != (profilInitial.telephone ?? '') ||
      _description != (profilInitial.description ?? '') ||
      _photoOctets != null;

  void changerGenre(String? valeur) {
    _genre = valeur;
    _erreurs.remove('genre');
    notifyListeners();
  }

  void changerTelephone(String valeur) {
    _telephone = valeur;
    _erreurs.remove('telephone');
    notifyListeners();
  }

  void changerDescription(String valeur) {
    _description = valeur;
    _erreurs.remove('description');
    notifyListeners();
  }

  void choisirPhoto(List<int> octets, String nom) {
    if (octets.length > ReglesProfil.photoMaxOctets) {
      _erreurs['photo'] = ReglesProfil.messagePhoto;
    } else {
      _photoOctets = octets;
      _photoNom = nom;
      _erreurs.remove('photo');
    }
    notifyListeners();
  }

  /// Vérification côté application, avant tout appel au serveur.
  bool _verifier() {
    _erreurs = {
      'telephone': ?ReglesProfil.verifierTelephone(_telephone),
      'description': ?ReglesProfil.verifierDescription(_description),
    };
    return _erreurs.isEmpty;
  }

  /// Renvoie true si le profil a été enregistré.
  Future<bool> enregistrer() async {
    _erreurGenerale = null;
    if (!_verifier()) {
      notifyListeners();
      return false;
    }

    _envoiEnCours = true;
    notifyListeners();

    final telephone = _telephone.trim();
    final description = _description.trim();
    try {
      _profilMisAJour = await _service.modifier(
        genre: _genre,
        telephone: telephone.isEmpty ? null : telephone,
        description: description.isEmpty ? null : description,
        photoOctets: _photoOctets,
        photoNom: _photoNom,
      );
      return true;
    } on ValidationException catch (e) {
      // 422 : chaque message sous son champ ; les autres en message général.
      _erreurs = {
        for (final entree in e.erreurs.entries)
          if (_champsAffiches.contains(entree.key)) entree.key: entree.value,
      };
      final autres = e.erreurs.entries
          .where((entree) => !_champsAffiches.contains(entree.key))
          .map((entree) => entree.value);
      if (autres.isNotEmpty) {
        _erreurGenerale = autres.first;
      } else if (_erreurs.isEmpty) {
        _erreurGenerale = e.message;
      }
      return false;
    } on ApiException catch (e) {
      _erreurGenerale = e.message;
      return false;
    } finally {
      _envoiEnCours = false;
      notifyListeners();
    }
  }
}
