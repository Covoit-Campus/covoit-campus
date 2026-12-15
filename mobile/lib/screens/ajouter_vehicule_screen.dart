import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../theme/app_theme.dart';
import '../view_models/ajouter_vehicule_view_model.dart';
import '../widgets/formulaire.dart';

/// Formulaire « Ajouter un véhicule » (maquette 109, TS17).
///
/// Se ferme en renvoyant la plaque du véhicule enregistré.
class AjouterVehiculeScreen extends StatefulWidget {
  const AjouterVehiculeScreen({super.key});

  @override
  State<AjouterVehiculeScreen> createState() => _AjouterVehiculeScreenState();
}

class _AjouterVehiculeScreenState extends State<AjouterVehiculeScreen> {
  /// Position de chaque champ, pour faire défiler jusqu'à une erreur.
  final _cles = {
    for (final champ in AjouterVehiculeViewModel.champs) champ: GlobalKey(),
  };

  Future<void> _enregistrer() async {
    final vm = context.read<AjouterVehiculeViewModel>();
    FocusScope.of(context).unfocus();
    final ok = await vm.enregistrer();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(vm.plaqueAjoutee);
      return;
    }
    final champ = _cles[vm.premierChampEnErreur]?.currentContext;
    if (champ != null && champ.mounted) {
      await Scrollable.ensureVisible(
        champ,
        duration: const Duration(milliseconds: 300),
      );
    }
  }

  Future<void> _choisirPhoto() async {
    final vm = context.read<AjouterVehiculeViewModel>();
    final photo = await choisirPhoto(context);
    if (photo != null && mounted) vm.choisirPhoto(photo.octets, photo.nom);
  }

  /// Libellé et champ. Le lecteur d'écran lit le libellé avec le champ.
  Widget _champ(String nom, String libelle, Widget champ) => Padding(
    key: _cles[nom],
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: LibelleChamp(libelle)),
        Semantics(label: libelle, child: champ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AjouterVehiculeViewModel>();
    final occupe = vm.envoiEnCours;

    InputDecoration decoration(String champ, {IconData? icone, String? aide}) =>
        InputDecoration(
          hintText: aide,
          prefixIcon: icone == null ? null : Icon(icone, size: 20),
          errorText: vm.erreur(champ),
          errorMaxLines: 3,
        );

    // A1 : quitter avec une saisie en cours demande confirmation (bouton
    // Annuler, flèche retour ou geste retour d'Android).
    return PopScope<Object?>(
      canPop: !occupe && (!vm.aUneSaisie || vm.plaqueAjoutee != null),
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || occupe) return;
        final abandonner = await confirmerAbandon(
          context,
          titre: "Abandonner l'ajout ?",
          message: 'Votre véhicule ne sera pas enregistré.',
        );
        if (abandonner && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.white,
          shape: const Border(bottom: BorderSide(color: AppColors.border)),
          title: const Text(
            'Ajouter un véhicule',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _champ(
                'marque',
                'Marque',
                _ChampMarque(
                  readOnly: occupe,
                  onChanged: vm.changerMarque,
                  decoration: decoration(
                    'marque',
                    icone: Icons.directions_car_outlined,
                    aide: 'Ex : Peugeot',
                  ),
                ),
              ),
              _champ(
                'modele',
                'Modèle',
                TextFormField(
                  key: const Key('champ-modele'),
                  readOnly: occupe,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  onChanged: vm.changerModele,
                  decoration: decoration(
                    'modele',
                    icone: Icons.directions_car_outlined,
                    aide: 'Ex : 208',
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _champ(
                      'annee',
                      'Année (facultatif)',
                      TextFormField(
                        key: const Key('champ-annee'),
                        readOnly: occupe,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ],
                        onChanged: vm.changerAnnee,
                        decoration: decoration('annee', aide: 'Ex : 2021'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _champ(
                      'couleur',
                      'Couleur',
                      DropdownButtonFormField<String>(
                        key: const Key('champ-couleur'),
                        initialValue: vm.couleur,
                        isExpanded: true,
                        hint: const Text('Choisir'),
                        items: [
                          for (final couleur in ReglesVehicule.couleurs)
                            DropdownMenuItem(
                              value: couleur,
                              child: Text(couleur),
                            ),
                        ],
                        onChanged: occupe ? null : vm.changerCouleur,
                        decoration: decoration('couleur'),
                      ),
                    ),
                  ),
                ],
              ),
              _champ(
                'plaque_immatriculation',
                'Immatriculation',
                TextFormField(
                  key: const Key('champ-plaque'),
                  readOnly: occupe,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [PlaqueFormatter()],
                  onChanged: vm.changerPlaque,
                  decoration: decoration(
                    'plaque_immatriculation',
                    icone: Icons.verified_user_outlined,
                    aide: 'Ex : AB-123-CD',
                  ),
                ),
              ),
              _champ(
                'nb_places',
                'Nombre de places',
                DropdownButtonFormField<int>(
                  key: const Key('champ-places'),
                  initialValue: vm.nbPlaces,
                  isExpanded: true,
                  hint: const Text('Conducteur compris'),
                  items: [
                    for (final n in ReglesVehicule.places)
                      DropdownMenuItem(value: n, child: Text('$n places')),
                  ],
                  onChanged: occupe ? null : vm.changerPlaces,
                  decoration: decoration(
                    'nb_places',
                    icone: Icons.person_outline,
                  ),
                ),
              ),
              _champ(
                'vignette_critair',
                "Vignette Crit'Air (facultatif)",
                DropdownButtonFormField<int?>(
                  key: const Key('champ-vignette'),
                  initialValue: vm.vignette,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(child: Text('Non renseignée')),
                    for (final n in ReglesVehicule.vignettes)
                      DropdownMenuItem(value: n, child: Text('Catégorie $n')),
                  ],
                  onChanged: occupe ? null : vm.changerVignette,
                  decoration: decoration(
                    'vignette_critair',
                    icone: Icons.eco_outlined,
                  ),
                ),
              ),
              Padding(
                key: _cles['photo'],
                padding: EdgeInsets.zero,
                child: _Photo(
                  octets: vm.photoOctets,
                  erreur: vm.erreur('photo'),
                  onChoisir: occupe ? null : _choisirPhoto,
                  onRetirer: occupe ? null : vm.retirerPhoto,
                ),
              ),
              if (vm.erreurGenerale != null) ...[
                const SizedBox(height: 16),
                ErrorMessage(vm.erreurGenerale!),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: occupe ? null : _enregistrer,
                child: occupe
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: 'Enregistrement en cours',
                        ),
                      )
                    : const Text('Enregistrer mon véhicule'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: occupe ? null : () => Navigator.maybePop(context),
                child: const Text('Annuler'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Met la plaque en forme pendant la saisie : « ab123cd » -> « AB-123-CD ».
class PlaqueFormatter extends TextInputFormatter {
  static final _ignores = RegExp('[^A-Z0-9]');

  static String formater(String saisie) {
    var v = saisie.toUpperCase().replaceAll(_ignores, '');
    if (v.length > 7) v = v.substring(0, 7);
    return [
      if (v.isNotEmpty) v.substring(0, v.length.clamp(0, 2)),
      if (v.length > 2) v.substring(2, v.length.clamp(2, 5)),
      if (v.length > 5) v.substring(5),
    ].join('-');
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final texte = formater(newValue.text);
    // Le curseur reste après le même caractère, même au milieu du texte.
    final fin = newValue.selection.end.clamp(0, newValue.text.length);
    final position = formater(newValue.text.substring(0, fin)).length;
    return TextEditingValue(
      text: texte,
      selection: TextSelection.collapsed(offset: position),
    );
  }
}

/// Marque : liste de suggestions, avec saisie libre si elle n'y est pas.
class _ChampMarque extends StatelessWidget {
  const _ChampMarque({
    required this.readOnly,
    required this.onChanged,
    required this.decoration,
  });

  final bool readOnly;
  final ValueChanged<String> onChanged;
  final InputDecoration decoration;

  @override
  Widget build(BuildContext context) {
    return Autocomplete<String>(
      optionsBuilder: (valeur) {
        final saisie = valeur.text.trim().toLowerCase();
        return ReglesVehicule.marques.where(
          (marque) =>
              marque.toLowerCase().contains(saisie) &&
              marque.toLowerCase() != saisie,
        );
      },
      onSelected: onChanged,
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
          TextFormField(
            key: const Key('champ-marque'),
            controller: controller,
            focusNode: focusNode,
            readOnly: readOnly,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            onChanged: onChanged,
            decoration: decoration.copyWith(
              suffixIcon: const Icon(Icons.expand_more),
            ),
          ),
    );
  }
}

/// Zone « Ajouter une photo », ou aperçu de la photo choisie.
class _Photo extends StatelessWidget {
  const _Photo({
    required this.octets,
    required this.erreur,
    required this.onChoisir,
    required this.onRetirer,
  });

  final List<int>? octets;
  final String? erreur;
  final VoidCallback? onChoisir;
  final VoidCallback? onRetirer;

  @override
  Widget build(BuildContext context) {
    final octets = this.octets;
    final erreur = this.erreur;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (octets == null)
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onChoisir,
              child: const Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.photo_camera_outlined, color: AppColors.primary),
                    SizedBox(height: 8),
                    Text(
                      'Ajouter une photo de votre véhicule',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Facultatif. Format JPG ou PNG, max 5 Mo',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            child: Image.memory(
              Uint8List.fromList(octets),
              height: 160,
              fit: BoxFit.cover,
              semanticLabel: 'Photo choisie pour le véhicule',
              errorBuilder: (context, error, stack) => const SizedBox(
                height: 160,
                child: Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: onChoisir,
                child: const Text('Changer la photo'),
              ),
              TextButton(onPressed: onRetirer, child: const Text('Retirer')),
            ],
          ),
        ],
        if (erreur != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              erreur,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
      ],
    );
  }
}
