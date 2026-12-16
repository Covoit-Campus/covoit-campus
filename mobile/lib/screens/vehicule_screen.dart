import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_messages.dart';
import '../view_models/vehicule_view_model.dart';
import '../widgets/fiche_vehicule.dart';

/// Écran « Mon véhicule », ouvert depuis le profil (US37, maquettes 111 et 112).
class VehiculeScreen extends StatelessWidget {
  const VehiculeScreen({super.key, this.vientDEtreAjoute = false});

  static const messageAjoute = 'Votre véhicule a bien été enregistré.';

  /// Vrai juste après l'ajout : affiche la confirmation (maquette 110).
  final bool vientDEtreAjoute;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<VehiculeViewModel>();
    final fiche = vm.fiche;
    final proprietaire = fiche?.peutModifier ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(proprietaire ? 'Mon véhicule' : 'Véhicule')),
      body: switch (vm.etat) {
        VehiculeEtat.chargement => const Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Chargement du véhicule',
          ),
        ),
        VehiculeEtat.erreur => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ErrorMessage(vm.messageErreur ?? 'Une erreur est survenue.'),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: vm.reessayer,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
        VehiculeEtat.succes => SingleChildScrollView(
          child: FicheVehicule(
            vehicule: fiche!.vehicule,
            peutModifier: fiche.peutModifier,
          ),
        ),
      },
      // Toujours visibles en bas de l'écran, même si la fiche défile.
      bottomNavigationBar: vm.etat == VehiculeEtat.succes && proprietaire
          ? ActionsVehicule(
              messageSucces: vientDEtreAjoute ? messageAjoute : null,
              // Modification et suppression arrivent en V2.
              onModifier: () => _bientot(context),
              onSupprimer: () => _bientot(context),
            )
          : null,
    );
  }

  static void _bientot(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Disponible dans une prochaine version.')),
    );
  }
}
