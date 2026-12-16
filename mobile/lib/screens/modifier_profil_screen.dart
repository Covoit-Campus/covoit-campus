import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/modifier_profil_view_model.dart';
import '../widgets/formulaire.dart';

/// Formulaire « Modifier le profil » (maquette 15, TS15).
class ModifierProfilScreen extends StatelessWidget {
  const ModifierProfilScreen({super.key});

  static const messageKeycloak =
      'Information gérée par Keycloak : ces informations proviennent de '
      'votre inscription et ne sont pas modifiables ici.';

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ModifierProfilViewModel>();
    final profil = vm.profilInitial;

    // A1 : quitter avec des modifications non enregistrées demande confirmation
    // (bouton Annuler, flèche retour ou geste retour d'Android).
    return PopScope<Object?>(
      canPop: !vm.aDesModifications || vm.profilMisAJour != null,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmerAbandon(context) && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Modifier le profil')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Photo(vm: vm),
            const SizedBox(height: 24),

            // Informations Keycloak : lecture seule.
            _ChampLectureSeule(libelle: 'Nom', valeur: profil.nom),
            _ChampLectureSeule(libelle: 'Prénom', valeur: profil.prenom),
            _ChampLectureSeule(
              libelle: 'E-mail universitaire',
              valeur: profil.emailUniversitaire,
            ),
            _ChampLectureSeule(
              libelle: 'Établissement',
              valeur: profil.etablissement ?? '—',
            ),
            const Text(
              messageKeycloak,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 24),

            // Champs modifiables.
            const LibelleChamp('Genre'),
            DropdownButtonFormField<String?>(
              key: const Key('champ-genre'),
              initialValue: vm.genre,
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Non renseigné'),
                ),
                for (final genre in ReglesProfil.genres)
                  DropdownMenuItem<String?>(value: genre, child: Text(genre)),
              ],
              onChanged: vm.envoiEnCours ? null : vm.changerGenre,
              decoration: InputDecoration(errorText: vm.erreur('genre')),
            ),
            const SizedBox(height: 16),
            const LibelleChamp('Téléphone'),
            TextFormField(
              key: const Key('champ-telephone'),
              initialValue: vm.telephone,
              keyboardType: TextInputType.phone,
              readOnly: vm.envoiEnCours,
              onChanged: vm.changerTelephone,
              decoration: InputDecoration(
                hintText: 'Ex : 06 12 34 56 78',
                errorText: vm.erreur('telephone'),
                errorMaxLines: 2,
              ),
            ),
            const SizedBox(height: 16),
            const LibelleChamp('Ma description (bio)'),
            TextFormField(
              key: const Key('champ-description'),
              initialValue: vm.description,
              minLines: 3,
              maxLines: 6,
              maxLength: ReglesProfil.descriptionMax,
              readOnly: vm.envoiEnCours,
              onChanged: vm.changerDescription,
              decoration: InputDecoration(
                hintText: 'Présentez-vous en quelques mots',
                errorText: vm.erreur('description'),
                errorMaxLines: 2,
              ),
            ),
            if (vm.erreurGenerale != null) ...[
              const SizedBox(height: 16),
              ErrorMessage(vm.erreurGenerale!),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: vm.envoiEnCours
                  ? null
                  : () => _enregistrer(context, vm),
              child: vm.envoiEnCours
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        semanticsLabel: 'Enregistrement en cours',
                      ),
                    )
                  : const Text('Enregistrer les modifications'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: vm.envoiEnCours
                  ? null
                  : () => Navigator.maybePop(context),
              child: const Text('Annuler'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _enregistrer(
  BuildContext context,
  ModifierProfilViewModel vm,
) async {
  FocusScope.of(context).unfocus();
  final ok = await vm.enregistrer();
  // Retour au profil avec le profil mis à jour (maquette 16).
  if (ok && context.mounted) {
    Navigator.of(context).pop(vm.profilMisAJour);
  }
}

Future<bool> _confirmerAbandon(BuildContext context) => confirmerAbandon(
  context,
  titre: 'Abandonner les modifications ?',
  message: 'Vos modifications ne seront pas enregistrées.',
);

Future<void> _choisirPhoto(
  BuildContext context,
  ModifierProfilViewModel vm,
) async {
  final photo = await choisirPhoto(context);
  if (photo != null) vm.choisirPhoto(photo.octets, photo.nom);
}

/// Photo actuelle (ou nouvelle photo choisie) et bouton pour la changer.
class _Photo extends StatelessWidget {
  const _Photo({required this.vm});

  final ModifierProfilViewModel vm;

  @override
  Widget build(BuildContext context) {
    final octets = vm.photoOctets;
    final url = vm.profilInitial.photoUrl;
    final ImageProvider<Object>? image = octets != null
        ? MemoryImage(Uint8List.fromList(octets))
        : url != null
        ? NetworkImage(url)
        : null;
    final erreur = vm.erreur('photo');

    return Column(
      children: [
        Semantics(
          label: 'Photo de profil',
          image: true,
          child: ExcludeSemantics(
            child: Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary, width: 2),
                  ),
                  child: CircleAvatar(
                    radius: 48,
                    backgroundColor: AppColors.primaryLight,
                    foregroundImage: image,
                    child: Text(
                      vm.profilInitial.initiales,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.primary,
                    child: Icon(
                      Icons.photo_camera,
                      size: 18,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        TextButton(
          onPressed: vm.envoiEnCours ? null : () => _choisirPhoto(context, vm),
          child: const Text('Changer la photo de profil'),
        ),
        if (erreur != null)
          Text(
            erreur,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.error),
          ),
      ],
    );
  }
}

/// Champ grisé avec un cadenas : information gérée par Keycloak.
class _ChampLectureSeule extends StatelessWidget {
  const _ChampLectureSeule({required this.libelle, required this.valeur});

  final String libelle;
  final String valeur;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LibelleChamp(libelle),
          TextFormField(
            initialValue: valeur,
            readOnly: true,
            style: const TextStyle(color: AppColors.textSecondary),
            decoration: const InputDecoration(
              fillColor: AppColors.background,
              suffixIcon: Icon(
                Icons.lock_outline,
                semanticLabel: 'Non modifiable',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
