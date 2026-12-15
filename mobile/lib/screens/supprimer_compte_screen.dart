import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Page « Supprimer mon compte » (maquette « supprimer-compte ») : explique
/// les conséquences avant de demander un accord explicite.
///
/// La suppression elle-même n'existe pas encore dans l'API : le bouton
/// l'annonce et rien n'est supprimé.
class SupprimerCompteScreen extends StatefulWidget {
  const SupprimerCompteScreen({super.key});

  static const messageIndisponible =
      'La suppression arrive dans une prochaine version. '
      "Votre compte n'a pas été supprimé.";

  @override
  State<SupprimerCompteScreen> createState() => _SupprimerCompteScreenState();
}

class _SupprimerCompteScreenState extends State<SupprimerCompteScreen> {
  bool _accepte = false;

  void _supprimer() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(SupprimerCompteScreen.messageIndisponible),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.white,
        centerTitle: false,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        title: const Text(
          'Supprimer mon compte',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _Avertissement(),
          const SizedBox(height: 24),
          const _Consequence(
            icone: Icons.delete_outline,
            texte:
                'Toutes vos données personnelles, historiques de trajets et '
                'avis seront définitivement effacés.',
          ),
          const _Consequence(
            icone: Icons.cancel_outlined,
            texte:
                'Tous vos trajets programmés en tant que conducteur ou '
                'passager seront annulés.',
          ),
          const _Consequence(
            icone: Icons.directions_car_outlined,
            texte: 'Le véhicule que vous avez enregistré sera supprimé.',
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: CheckboxListTile(
              controlAffinity: ListTileControlAffinity.leading,
              value: _accepte,
              onChanged: (valeur) => setState(() => _accepte = valeur ?? false),
              title: const Text(
                "Je comprends et j'accepte que cette action soit définitive "
                'et irréversible.',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              // Case non cochée : bouton gris.
              disabledBackgroundColor: AppColors.border,
            ),
            onPressed: _accepte ? _supprimer : null,
            child: const Text('Supprimer définitivement mon compte'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
            ),
            onPressed: () => Navigator.maybePop(context),
            child: const Text('Conserver mon compte'),
          ),
        ],
      ),
    );
  }
}

/// Encart rouge en haut de la page.
class _Avertissement extends StatelessWidget {
  const _Avertissement();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.error),
      ),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.white,
            child: Icon(Icons.warning_amber_rounded, color: AppColors.error),
          ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(
              'Attention : action irréversible',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                color: AppColors.errorText,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Nous sommes désolés de vous voir partir. Prenez un moment pour '
            'comprendre les conséquences :',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Consequence extends StatelessWidget {
  const _Consequence({required this.icone, required this.texte});

  final IconData icone;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.border,
            child: Icon(icone, size: 18, color: AppColors.textPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              texte,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
