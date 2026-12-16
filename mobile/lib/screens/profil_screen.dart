import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/profil.dart';
import '../models/vehicule.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/profil_view_model.dart';

/// Écran Profil (maquettes 12 à 14).
class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfilViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        centerTitle: false,
        actions: [
          PopupMenuButton<String>(
            tooltip: "Plus d'options",
            icon: const Icon(Icons.more_horiz),
            enabled: vm.profil != null,
            onSelected: (_) => _modifier(context, vm),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'modifier',
                child: Text('Modifier mes informations'),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: switch (vm.etat) {
        ProfilEtat.chargement => const Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Chargement du profil',
          ),
        ),
        ProfilEtat.erreur => _Erreur(
          message: vm.messageErreur ?? 'Une erreur est survenue.',
          onReessayer: vm.reessayer,
        ),
        ProfilEtat.succes => _Contenu(profil: vm.profil!),
      },
    );
  }
}

/// Ouvre « Modifier le profil » (TS15) puis, au retour, affiche le profil
/// mis à jour et le message de confirmation (maquette 16).
Future<void> _modifier(BuildContext context, ProfilViewModel vm) async {
  final profil = vm.profil;
  if (profil == null) return;
  final misAJour = await context.push<Profil>(
    AppRoutes.modifierProfil,
    extra: profil,
  );
  if (misAJour == null || !context.mounted) return;
  vm.remplacer(misAJour);
  AppSnackBar.succes(context, 'Vos informations ont bien été mises à jour.');
}

/// Ouvre « Devenir conducteur » (TS17). Après l'ajout d'un véhicule, recharge
/// le profil puis affiche la fiche du véhicule (maquette 110).
Future<void> _devenirConducteur(BuildContext context) async {
  final vm = context.read<ProfilViewModel>();
  final plaque = await context.push<String>(AppRoutes.devenirConducteur);
  if (plaque == null || !context.mounted) return;
  context.push(AppRoutes.vehiculeDe(plaque), extra: true);
  await vm.charger();
}

/// État d'erreur avec « Réessayer » (E1).
class _Erreur extends StatelessWidget {
  const _Erreur({required this.message, required this.onReessayer});

  final String message;
  final VoidCallback onReessayer;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ErrorMessage(message),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onReessayer,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Contenu extends StatelessWidget {
  const _Contenu({required this.profil});

  final Profil profil;

  @override
  Widget build(BuildContext context) {
    final aPropos = profil.telephone != null || profil.description != null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _EnTete(profil: profil),
        if (aPropos) ...[const SizedBox(height: 16), _APropos(profil: profil)],
        const SizedBox(height: 16),
        _Menu(profil: profil),
      ],
    );
  }
}

/// Photo, nom, type de membre, campus, e-mail et université.
class _EnTete extends StatelessWidget {
  const _EnTete({required this.profil});

  final Profil profil;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final secondaire = textTheme.bodyMedium?.copyWith(
      color: AppColors.textSecondary,
    );

    // « étudiant » -> « Étudiant », puis le campus s'il existe.
    final type = profil.typeMembre.isEmpty
        ? ''
        : profil.typeMembre[0].toUpperCase() + profil.typeMembre.substring(1);
    final sousTitre = profil.campus == null
        ? type
        : '$type - Campus ${profil.campus}';
    final nomAffiche = profil.nom.isEmpty
        ? profil.prenom
        : '${profil.prenom} ${profil.nom[0]}.';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _Avatar(profil: profil),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nomAffiche,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(sousTitre, style: secondaire),
                  Text(
                    [
                      profil.emailUniversitaire,
                      if (profil.universite != null) profil.universite!,
                    ].join(' • '),
                    style: secondaire,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Photo de profil, ou initiales si aucune photo.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.profil});

  final Profil profil;

  @override
  Widget build(BuildContext context) {
    final photo = profil.photoUrl;

    return Semantics(
      label: 'Photo de profil',
      image: true,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 2),
          ),
          child: CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.primaryLight,
            foregroundImage: photo == null ? null : NetworkImage(photo),
            child: Text(
              profil.initiales,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Téléphone et description (affichés seulement s'ils sont renseignés).
class _APropos extends StatelessWidget {
  const _APropos({required this.profil});

  final Profil profil;

  @override
  Widget build(BuildContext context) {
    final telephone = profil.telephone;
    final description = profil.description;

    return Card(
      child: Column(
        children: [
          if (telephone != null)
            ListTile(
              leading: const Icon(Icons.phone_outlined),
              title: const Text('Téléphone'),
              subtitle: Text(telephone),
            ),
          if (telephone != null && description != null)
            const Divider(height: 1),
          if (description != null)
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Description'),
              subtitle: Text(description),
            ),
        ],
      ),
    );
  }
}

/// Menu du profil, avec le bloc véhicule (TS19) ou « Devenir conducteur » (TS17).
class _Menu extends StatelessWidget {
  const _Menu({required this.profil});

  final Profil profil;

  @override
  Widget build(BuildContext context) {
    final vehicule = profil.estConducteur ? profil.vehicules.first : null;

    final tuiles = [
      _tuile(
        Icons.star_border,
        'Mes avis',
        onTap: () => context.push(AppRoutes.avis),
      ),
      if (vehicule != null)
        _tuile(
          Icons.directions_car_outlined,
          'Mes véhicules',
          sousTitre: _resume(vehicule),
          onTap: () => context.push(
            AppRoutes.vehiculeDe(vehicule.plaqueImmatriculation),
          ),
        )
      else
        _tuile(
          Icons.directions_car_outlined,
          'Devenir conducteur',
          sousTitre: 'Ajoutez un véhicule pour proposer des trajets',
          onTap: () => _devenirConducteur(context),
        ),
      _tuile(
        Icons.tune,
        'Préférences de voyage',
        onTap: () => context.push(AppRoutes.preferences),
      ),
      _tuile(
        Icons.settings_outlined,
        'Paramètres',
        onTap: () => context.push(AppRoutes.parametres),
      ),
      _tuile(
        Icons.help_outline,
        'Aide & Support',
        onTap: () => context.push(AppRoutes.aide),
      ),
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, tuile) in tuiles.indexed) ...[
            if (i > 0) const Divider(height: 1),
            tuile,
          ],
        ],
      ),
    );
  }

  static String _resume(Vehicule v) => [
    v.nomComplet,
    if (v.couleur != null) v.couleur!,
    if (v.nbPlaces != null) '${v.nbPlaces} places',
  ].join(' · ');

  static Widget _tuile(
    IconData icone,
    String titre, {
    String? sousTitre,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.background,
        child: Icon(icone, size: 20, color: AppColors.textPrimary),
      ),
      title: Text(titre, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: sousTitre == null ? null : Text(sousTitre),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
