import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/adresse.dart';
import '../services/adresse_service.dart';
import '../services/api_client.dart';

enum ChampAdresseEtat {
  /// Rien à chercher : champ vide, saisie trop courte ou adresse choisie.
  repos,
  chargement,
  resultats,
  introuvable,
  erreur,
}

/// Logique de ChampAdresse (TS21) : quand appeler l'API et quoi proposer.
class ChampAdresseViewModel extends ChangeNotifier {
  ChampAdresseViewModel(this._service, {Adresse? initiale})
    : _choisie = initiale,
      _texte = initiale?.libelle ?? '';

  /// Écoconception (CGT V2, partie 3.5) : pas d'appel avant 3 caractères, ni
  /// avant 300 ms sans frappe.
  static const longueurMin = 3;
  static const attente = Duration(milliseconds: 300);

  final AdresseService _service;

  ChampAdresseEtat _etat = ChampAdresseEtat.repos;
  String _texte;
  Adresse? _choisie;
  List<Adresse> _campus = const [];
  List<Adresse> _adresses = const [];
  String? _messageErreur;
  Timer? _minuteur;
  bool _ferme = false;

  /// Numéro de la dernière recherche : une réponse en retard est ignorée.
  int _recherche = 0;

  ChampAdresseEtat get etat => _etat;
  String get texte => _texte;
  String? get messageErreur => _messageErreur;

  /// Adresse choisie, null tant que l'utilisateur n'a pas touché une ligne.
  Adresse? get choisie => _choisie;

  /// Campus à proposer : tous avant la saisie, puis ceux qui correspondent.
  List<Adresse> get campus {
    if (_choisie != null) return const [];
    final saisie = _simplifier(_texte);
    return [
      for (final c in _campus)
        if (_simplifier('${c.libelle} ${c.adresseCampus}').contains(saisie)) c,
    ];
  }

  /// Adresses trouvées par l'API.
  List<Adresse> get adresses => _adresses;

  /// Charge les campus. Un échec ne bloque pas la saisie d'une adresse.
  Future<void> chargerCampus() async {
    try {
      _campus = await _service.fetchCampus();
      _notifier();
    } catch (_) {
      // Le champ reste utilisable sans les campus.
    }
  }

  /// À appeler à chaque frappe.
  void saisir(String texte) {
    if (texte == _texte) return;
    final avant = _texte.trim();
    _texte = texte;

    // Un espace de plus ne change ni la recherche ni l'adresse choisie.
    if (texte.trim() == avant) return;
    _choisie = null;
    _arreterRecherche();

    if (texte.trim().length < longueurMin) {
      _adresses = const [];
      _changer(ChampAdresseEtat.repos);
      return;
    }
    _minuteur = Timer(attente, _chercher);
    notifyListeners();
  }

  void choisir(Adresse adresse) {
    _arreterRecherche();
    _choisie = adresse;
    _texte = adresse.libelle;
    _adresses = const [];
    _changer(ChampAdresseEtat.repos);
  }

  void effacer() {
    _arreterRecherche();
    _choisie = null;
    _texte = '';
    _adresses = const [];
    _changer(ChampAdresseEtat.repos);
  }

  Future<void> reessayer() => _chercher();

  Future<void> _chercher() async {
    _arreterRecherche();
    final recherche = _recherche;
    _changer(ChampAdresseEtat.chargement);

    try {
      final adresses = await _service.suggerer(_texte.trim());
      if (recherche != _recherche) return;
      _adresses = adresses;
      _changer(
        adresses.isEmpty && campus.isEmpty
            ? ChampAdresseEtat.introuvable
            : ChampAdresseEtat.resultats,
      );
    } on ApiException catch (e) {
      _echouer(recherche, switch (e) {
        ValidationException(:final erreurs) => erreurs['q'] ?? e.message,
        _ => e.message,
      });
    } catch (_) {
      // JSON inattendu (champ manquant, mauvais type...).
      _echouer(recherche, 'Réponse inattendue du serveur.');
    }
  }

  void _echouer(int recherche, String message) {
    if (recherche != _recherche) return;
    _adresses = const [];
    _changer(ChampAdresseEtat.erreur, message);
  }

  /// Annule l'attente et la recherche en cours.
  void _arreterRecherche() {
    _minuteur?.cancel();
    _recherche++;
  }

  void _changer(ChampAdresseEtat etat, [String? message]) {
    _etat = etat;
    _messageErreur = message;
    _notifier();
  }

  void _notifier() {
    if (!_ferme) notifyListeners();
  }

  /// Compare sans tenir compte des majuscules ni des accents.
  static String _simplifier(String texte) {
    const avec = 'àâäçéèêëîïôöùûü';
    const sans = 'aaaceeeeiioouuu';
    var simple = texte.trim().toLowerCase();
    for (var i = 0; i < avec.length; i++) {
      simple = simple.replaceAll(avec[i], sans[i]);
    }
    return simple;
  }

  @override
  void dispose() {
    _ferme = true;
    _arreterRecherche();
    super.dispose();
  }
}
