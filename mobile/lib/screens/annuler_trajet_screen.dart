import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/annuler_trajet_view_model.dart';

/// Écran « Annuler le trajet » (US11, scénario 3.5.11, maquette 38), ouvert
/// par le bouton du détail du trajet.
///
/// Le conducteur choisit une raison puis confirme. Une fois le trajet annulé,
/// « Mes trajets » s'affiche avec un message (maquettes 39 et 40). Renoncer
/// ne change rien (A1).
class AnnulerTrajetScreen extends StatelessWidget {
  const AnnulerTrajetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AnnulerTrajetViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Annuler le trajet')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Pourquoi annulez-vous ce trajet ?',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          const Text(
            'Les passagers qui ont réservé seront prévenus et leurs '
            'réservations seront annulées.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          RadioGroup<String>(
            groupValue: vm.raison,
            onChanged: (raison) {
              if (raison != null) vm.choisirRaison(raison);
            },
            child: Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final raison in AnnulerTrajetViewModel.raisons)
                    RadioListTile<String>(value: raison, title: Text(raison)),
                ],
              ),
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
            spacing: 10,
            children: [
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.error,
                  disabledBackgroundColor: AppColors.border,
                ),
                onPressed: vm.peutAnnuler ? () => _confirmer(context) : null,
                child: vm.envoi
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: 'Annulation en cours',
                        ),
                      )
                    : const Text('Annuler le trajet'),
              ),
              // A1 : on renonce, rien ne change
              OutlinedButton(
                onPressed: vm.envoi ? null : () => context.pop(),
                child: const Text('Garder mon trajet'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Demande de confirmation, puis annulation et retour à « Mes trajets ».
Future<void> _confirmer(BuildContext context) async {
  final vm = context.read<AnnulerTrajetViewModel>();
  final confirme = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Annuler ce trajet ?'),
      content: Text(
        'Raison : ${vm.motif}\n\n'
        'Cette action est définitive : le trajet ne pourra plus être '
        'réservé.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Non'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          child: const Text('Oui, annuler'),
        ),
      ],
    ),
  );
  if (confirme != true || !context.mounted) return;

  if (await vm.annuler() && context.mounted) {
    // liste rechargee avec le trajet dans « Passés » (maquettes 39 et 40)
    context.go(AppRoutes.trajetsApresAnnulation(vm.idTrajet));
  }
}
