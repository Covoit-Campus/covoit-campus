import 'package:flutter/foundation.dart';

import '../services/api_client.dart';
import '../services/trajet_service.dart';

/// État de l'écran « Annuler le trajet » (US11, TS30, maquette 38) : la
/// raison choisie, puis l'appel à l'API une fois l'annulation confirmée.
class AnnulerTrajetViewModel extends ChangeNotifier {
  AnnulerTrajetViewModel(this._service, this.idTrajet);

  /// Raisons proposées (maquette 38). La dernière ouvre un champ libre.
  static const raisons = [
    'Voiture en panne',
    'Imprévu personnel',
    'Cours annulé ou déplacé',
    'Problème de santé',
    autreRaison,
  ];
  static const autreRaison = 'Autre raison';

  final TrajetService _service;
  final int idTrajet;

  String? _raison;
  String _precision = '';
  bool _envoi = false;
  String? _erreur;

  String? get raison => _raison;
  String get precision => _precision;

  /// Vrai pendant l'appel à l'API : le bouton est désactivé.
  bool get envoi => _envoi;

  /// Message à afficher sous le formulaire (409, réseau...).
  String? get erreur => _erreur;

  /// Vrai si « Autre raison » est choisie : le champ libre est obligatoire.
  bool get autre => _raison == autreRaison;

  /// Motif envoyé à l'API, null tant qu'il manque quelque chose.
  String? get motif {
    if (_raison == null) return null;
    if (!autre) return _raison;
    final texte = _precision.trim();
    return texte.isEmpty ? null : texte;
  }

  bool get peutAnnuler => motif != null && !_envoi;

  void choisirRaison(String raison) {
    _raison = raison;
    _erreur = null;
    notifyListeners();
  }

  void changerPrecision(String texte) {
    _precision = texte;
    notifyListeners();
  }

  /// Annule le trajet. Vrai si c'est fait ; sinon [erreur] dit pourquoi.
  Future<bool> annuler() async {
    final motif = this.motif;
    if (motif == null || _envoi) return false;

    _envoi = true;
    _erreur = null;
    notifyListeners();

    var ok = false;
    try {
      await _service.annuler(idTrajet, motif);
      ok = true;
    } on ApiException catch (e) {
      // 409 : deja annule, termine ou parti ; le message vient de l'api
      _erreur = e.message;
    } catch (_) {
      _erreur = 'Réponse inattendue du serveur.';
    }
    _envoi = false;
    notifyListeners();
    return ok;
  }
}
