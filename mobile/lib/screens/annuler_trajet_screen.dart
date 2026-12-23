import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/trajet_detail.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../theme/app_theme.dart';
import '../view_models/annuler_trajet_view_model.dart';
import 'mes_trajets_screen.dart' show dateCourte;

/// Écran « Annuler mon trajet » (US11, scénario 3.5.11, maquette 38), ouvert
/// par le bouton du détail du trajet.
///
/// Avertissement, résumé du trajet, motif à choisir, puis « Confirmer
/// l'annulation ». Une fois le trajet annulé, « Mes trajets » s'affiche avec
/// un message (maquettes 39 et 40). Revenir en arrière ne change rien (A1).
class AnnulerTrajetScreen extends StatelessWidget {
  const AnnulerTrajetScreen({super.key, this.trajet});

  /// Trajet passé par le détail, pour le résumé. Null : pas de résumé.
  final TrajetDetail? trajet;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AnnulerTrajetViewModel>();
    final trajet = this.trajet;

    return Scaffold(
      appBar: AppBar(title: const Text('Annuler mon trajet')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _Encart(
            icone: Icons.warning_amber_rounded,
            texte:
                'Cette action est définitive : le trajet ne sera plus '
                'proposé aux autres membres.',
            fond: AppColors.errorLight,
            couleur: AppColors.errorText,
          ),
          if (trajet != null) ...[
            const SizedBox(height: 16),
            _Resume(trajet: trajet),
          ],
          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: const Text(
              "Motif de l'annulation",
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
          ),
          const SizedBox(height: 10),
          RadioGroup<String>(
            groupValue: vm.raison,
            onChanged: (raison) {
              if (raison != null) vm.choisirRaison(raison);
            },
            child: Column(
              spacing: 10,
              children: [
                for (final raison in AnnulerTrajetViewModel.raisons)
                  _Motif(
                    raison: raison,
                    choisi: vm.raison == raison,
                    onTap: () => vm.choisirRaison(raison),
                  ),
              ],
            ),
          ),
          if (vm.autre) ...[
            const SizedBox(height: 12),
            TextField(
              autofocus: true,
              maxLength: 500,
              maxLines: 3,
              onChanged: vm.changerPrecision,
              decoration: const InputDecoration(
                labelText: 'Précisez la raison',
              ),
            ),
          ],
          if (vm.erreur case final erreur?) ...[
            const SizedBox(height: 12),
            ErrorMessage(erreur),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const _Encart(
                texte:
                    'Si vous avez des réservations en cours, tous vos '
                    'passagers seront automatiquement informés.',
                fond: AppColors.warningLight,
                couleur: AppColors.warning,
                centre: true,
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.error,
                  disabledBackgroundColor: AppColors.border,
                ),
                onPressed: vm.peutAnnuler ? () => _annuler(context) : null,
                child: vm.envoi
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: 'Annulation en cours',
                        ),
                      )
                    : const Text("Confirmer l'annulation"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Annule puis revient à « Mes trajets » (maquettes 39 et 40).
Future<void> _annuler(BuildContext context) async {
  final vm = context.read<AnnulerTrajetViewModel>();
  if (await vm.annuler() && context.mounted) {
    context.go(AppRoutes.trajetsApresAnnulation(vm.idTrajet));
  }
}

/// Encart rouge en haut, orange en bas (maquette 38).
class _Encart extends StatelessWidget {
  const _Encart({
    required this.texte,
    required this.fond,
    required this.couleur,
    this.icone,
    this.centre = false,
  });

  final String texte;
  final Color fond;
  final Color couleur;
  final IconData? icone;
  final bool centre;

  @override
  Widget build(BuildContext context) {
    final icone = this.icone;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: couleur.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icone != null) ...[
            Icon(icone, color: couleur, size: 20),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              texte,
              textAlign: centre ? TextAlign.center : TextAlign.start,
              style: TextStyle(color: couleur, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// « Résumé du trajet » : départ, arrivée, jour et heure.
class _Resume extends StatelessWidget {
  const _Resume({required this.trajet});

  final TrajetDetail trajet;

  @override
  Widget build(BuildContext context) {
    final date = dateCourte(
      trajet.dateHeureDepart,
      DateTime.now(),
    ).replaceFirst(' • ', ' à ');

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'RÉSUMÉ DU TRAJET',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Semantics(
              label: 'De ${trajet.depart.nom} à ${trajet.arrivee.nom}',
              excludeSemantics: true,
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      trajet.depart.nom,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(
                      Icons.arrow_forward,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      trajet.arrivee.nom,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              date,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Un motif : texte à gauche, bouton radio à droite, bordure verte s'il est
/// choisi (maquette 38).
class _Motif extends StatelessWidget {
  const _Motif({
    required this.raison,
    required this.choisi,
    required this.onTap,
  });

  final String raison;
  final bool choisi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: BorderSide(
          color: choisi ? AppColors.primary : AppColors.border,
          width: choisi ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 4),
          child: Row(
            children: [
              Expanded(child: Text(raison)),
              Radio<String>(value: raison),
            ],
          ),
        ),
      ),
    );
  }
}
