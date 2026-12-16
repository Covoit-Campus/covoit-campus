import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/adresse.dart';
import '../services/adresse_service.dart';
import '../services/api_client.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/champ_adresse_view_model.dart';
import 'formulaire.dart';

/// Champ d'adresse avec suggestions (TS21, maquettes « recherche-depart » et
/// « creer-trajet-depart »). Utilisé par TS24, TS28 et TS32.
///
/// ```dart
/// ChampAdresse(
///   libelle: 'Départ',
///   onChanged: (adresse) => vm.changerDepart(adresse),
/// )
/// ```
///
/// Les suggestions s'affichent sous le champ : le placer dans une page qui
/// défile. [onChanged] reçoit l'adresse choisie, puis null dès que
/// l'utilisateur modifie le texte : il doit alors en choisir une autre.
class ChampAdresse extends StatefulWidget {
  const ChampAdresse({
    super.key,
    required this.onChanged,
    this.libelle,
    this.initiale,
    this.erreur,
    this.autofocus = false,
    this.enabled = true,
  });

  final ValueChanged<Adresse?> onChanged;

  /// Texte au-dessus du champ, ex. « Départ ». Null : pas de libellé.
  final String? libelle;

  /// Adresse déjà connue, ex. pour modifier un trajet (TS28).
  final Adresse? initiale;

  /// Erreur du formulaire, ex. « Choisissez un lieu de départ. »
  final String? erreur;

  /// Vrai si le champ est seul sur sa page, comme dans la maquette.
  final bool autofocus;

  /// Faux pendant l'envoi du formulaire.
  final bool enabled;

  static const aide = 'Adresse, ville ou campus';
  static const messageIntrouvable =
      'Adresse introuvable. Vérifiez la saisie ou précisez la ville.';

  @override
  State<ChampAdresse> createState() => _ChampAdresseState();
}

class _ChampAdresseState extends State<ChampAdresse> {
  late final ChampAdresseViewModel _vm;
  late final TextEditingController _controleur;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _vm = ChampAdresseViewModel(
      AdresseService(context.read<ApiClient>()),
      initiale: widget.initiale,
    )..chargerCampus();
    _controleur = TextEditingController(text: _vm.texte);
  }

  @override
  void dispose() {
    _vm.dispose();
    _controleur.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Lance [action], puis prévient le formulaire si l'adresse a changé.
  void _agir(VoidCallback action) {
    final avant = _vm.choisie;
    action();
    if (_controleur.text != _vm.texte) _controleur.text = _vm.texte;
    if (_vm.choisie != avant) widget.onChanged(_vm.choisie);
  }

  void _choisir(Adresse adresse) {
    _agir(() => _vm.choisir(adresse));
    _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final libelle = widget.libelle;

    // Toucher une suggestion ne compte pas comme un appui hors du champ.
    return TextFieldTapRegion(
      child: ListenableBuilder(
        listenable: Listenable.merge([_vm, _focus]),
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (libelle != null) ExcludeSemantics(child: LibelleChamp(libelle)),
            Semantics(
              label: libelle,
              child: TextField(
                controller: _controleur,
                focusNode: _focus,
                autofocus: widget.autofocus,
                enabled: widget.enabled,
                keyboardType: TextInputType.streetAddress,
                textInputAction: TextInputAction.search,
                autocorrect: false,
                inputFormatters: [LengthLimitingTextInputFormatter(200)],
                onChanged: (texte) => _agir(() => _vm.saisir(texte)),
                decoration: InputDecoration(
                  hintText: ChampAdresse.aide,
                  errorText: widget.erreur,
                  errorMaxLines: 3,
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  suffixIcon: _vm.texte.isEmpty || !widget.enabled
                      ? null
                      : IconButton(
                          tooltip: "Effacer l'adresse",
                          icon: const Icon(Icons.cancel_outlined, size: 20),
                          onPressed: () {
                            _agir(_vm.effacer);
                            _focus.requestFocus();
                          },
                        ),
                ),
              ),
            ),
            if (_focus.hasFocus && _vm.choisie == null)
              _Suggestions(vm: _vm, onChoisir: _choisir),
          ],
        ),
      ),
    );
  }
}

/// Campus, adresses trouvées et état de la recherche, sous le champ.
class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.vm, required this.onChoisir});

  final ChampAdresseViewModel vm;
  final ValueChanged<Adresse> onChoisir;

  @override
  Widget build(BuildContext context) {
    final lignes = [...vm.campus, ...vm.adresses];

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (lignes.isNotEmpty) ...[
            Semantics(
              header: true,
              child: Text(
                vm.texte.trim().isEmpty ? 'Campus suggérés' : 'Résultats',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            for (final adresse in lignes)
              _Suggestion(adresse: adresse, onTap: () => onChoisir(adresse)),
          ],
          switch (vm.etat) {
            ChampAdresseEtat.chargement => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    semanticsLabel: "Recherche d'adresses en cours",
                  ),
                ),
              ),
            ),
            ChampAdresseEtat.introuvable => Semantics(
              liveRegion: true,
              child: const Text(
                ChampAdresse.messageIntrouvable,
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            ChampAdresseEtat.erreur => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                children: [
                  ErrorMessage(vm.messageErreur ?? 'Une erreur est survenue.'),
                  TextButton(
                    onPressed: vm.reessayer,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
            ChampAdresseEtat.repos ||
            ChampAdresseEtat.resultats => const SizedBox.shrink(),
          },
        ],
      ),
    );
  }
}

class _Suggestion extends StatelessWidget {
  const _Suggestion({required this.adresse, required this.onTap});

  final Adresse adresse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Material : l'effet d'appui reste visible sur un fond coloré.
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        leading: CircleAvatar(
          radius: 16,
          backgroundColor: AppColors.border,
          child: Icon(
            adresse.estCampus
                ? Icons.school_outlined
                : Icons.location_on_outlined,
            size: 18,
            color: AppColors.textPrimary,
          ),
        ),
        title: Text(
          adresse.titre,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          adresse.precision,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        onTap: onTap,
      ),
    );
  }
}
