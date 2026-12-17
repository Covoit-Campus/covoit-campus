import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../theme/app_theme.dart';

/// Libellé en majuscules au-dessus d'un champ (comme la maquette).
class LibelleChamp extends StatelessWidget {
  const LibelleChamp(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        texte.toUpperCase(),
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Champ qui ouvre un choix au lieu du clavier (date, heure...).
class ChampSelection extends StatelessWidget {
  const ChampSelection({
    super.key,
    required this.libelle,
    required this.valeur,
    required this.icone,
    required this.onTap,
    this.aide,
    this.erreur,
  });

  final String libelle;
  final String valeur;
  final IconData icone;

  /// Null : champ désactivé, pendant l'envoi du formulaire.
  final VoidCallback? onTap;

  /// Texte sous le champ, ex. « Modifié (auparavant 08:30) ».
  final String? aide;
  final String? erreur;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: LibelleChamp(libelle)),
        Semantics(
          label: libelle,
          button: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppTheme.radius),
            child: InputDecorator(
              decoration: InputDecoration(
                enabled: onTap != null,
                suffixIcon: Icon(icone, size: 20),
                helperText: aide,
                errorText: erreur,
                errorMaxLines: 2,
              ),
              child: Text(valeur, style: const TextStyle(fontSize: 16)),
            ),
          ),
        ),
      ],
    );
  }
}

/// A1 : demande s'il faut quitter un formulaire sans enregistrer.
Future<bool> confirmerAbandon(
  BuildContext context, {
  required String titre,
  required String message,
}) async {
  final abandonner = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titre),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Continuer'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Abandonner'),
        ),
      ],
    ),
  );
  return abandonner ?? false;
}

/// Photo prise dans la galerie ou avec l'appareil photo, ou null si
/// l'utilisateur renonce.
Future<({List<int> octets, String nom})?> choisirPhoto(
  BuildContext context,
) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choisir dans la galerie'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Prendre une photo'),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
        ],
      ),
    ),
  );
  if (source == null) return null;

  try {
    // Photo réduite sur le téléphone avant l'envoi : moins de données
    // transférées (écoconception). Le serveur la recompresse ensuite.
    final fichier = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1080,
      maxHeight: 1080,
      imageQuality: 80,
    );
    if (fichier == null) return null;
    return (octets: await fichier.readAsBytes(), nom: fichier.name);
  } on PlatformException {
    if (context.mounted) {
      AppSnackBar.erreur(
        context,
        "Impossible d'accéder aux photos ou à l'appareil photo.",
      );
    }
    return null;
  }
}
