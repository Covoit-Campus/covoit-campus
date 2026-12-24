import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../view_models/liste_a_venir_view_model.dart';

/// Liste commune des onglets « Conducteur » et « Passager » de Mes trajets :
/// chargement, erreur, liste vide (A1), boutons « À venir » et « Passés »,
/// et page suivante quand le bas de la liste est visible.
class ListeAVenir<T> extends StatelessWidget {
  const ListeAVenir({
    super.key,
    required this.vm,
    required this.carte,
    required this.aucun,
    required this.aucunAVenir,
    required this.aucunPasse,
    required this.chargement,
  });

  final ListeAVenirViewModel<T> vm;

  /// Carte d'un élément de la liste.
  final Widget Function(BuildContext context, T element) carte;

  /// Écran affiché quand la liste est entièrement vide (A1).
  final Widget aucun;

  /// Messages quand un seul des deux boutons est vide.
  final String aucunAVenir;
  final String aucunPasse;

  /// Texte lu par le lecteur d'écran pendant le chargement.
  final String chargement;

  @override
  Widget build(BuildContext context) {
    return switch (vm.etat) {
      EtatListe.chargement => Center(
        child: CircularProgressIndicator(semanticsLabel: chargement),
      ),
      EtatListe.erreur => Center(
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
      // boutons toujours affiches : meme ecran pour les deux onglets, meme
      // quand la liste est vide (A1)
      EtatListe.succes => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: FiltresAVenirPasses(
              passes: vm.passes,
              onChoisir: vm.afficherPasses,
            ),
          ),
          Expanded(child: vm.aucun ? aucun : _liste(context)),
        ],
      ),
    };
  }

  Widget _liste(BuildContext context) {
    final elements = vm.elements;

    if (elements.isEmpty) {
      return vm.aUneSuite
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  vm.passes ? aucunPasse : aucunAVenir,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            );
    }

    return RefreshIndicator(
      onRefresh: vm.charger,
      child: NotificationListener<ScrollNotification>(
        // page suivante quand on arrive pres du bas de la liste
        onNotification: (notification) {
          if (notification.metrics.extentAfter < 300) vm.chargerSuite();
          return false;
        },
        child: ListView.separated(
          // marge du bas pour ne pas cacher la derniere carte sous la barre
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          itemCount: elements.length + (vm.aUneSuite ? 1 : 0),
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == elements.length) {
              // bas de la liste visible (liste courte comprise) : page
              // suivante, sauf apres un echec (on attend un defilement)
              if (!vm.erreurSuite) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => vm.chargerSuite(),
                );
              }
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            return carte(context, elements[index]);
          },
        ),
      ),
    );
  }
}

/// Boutons « À venir » et « Passés » (maquettes 61 et 63).
class FiltresAVenirPasses extends StatelessWidget {
  const FiltresAVenirPasses({
    super.key,
    required this.passes,
    required this.onChoisir,
  });

  final bool passes;
  final ValueChanged<bool> onChoisir;

  @override
  Widget build(BuildContext context) {
    Widget bouton(String libelle, bool valeur) {
      final choisi = passes == valeur;
      final style = ButtonStyle(
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        minimumSize: const WidgetStatePropertyAll(Size.fromHeight(40)),
        side: WidgetStatePropertyAll(
          BorderSide(color: choisi ? AppColors.primary : AppColors.border),
        ),
      );
      return Expanded(
        child: Semantics(
          selected: choisi,
          child: choisi
              ? FilledButton(
                  onPressed: () => onChoisir(valeur),
                  style: style,
                  child: Text(libelle),
                )
              : OutlinedButton(
                  onPressed: () => onChoisir(valeur),
                  style: style.copyWith(
                    foregroundColor: const WidgetStatePropertyAll(
                      AppColors.textSecondary,
                    ),
                    backgroundColor: const WidgetStatePropertyAll(
                      AppColors.white,
                    ),
                  ),
                  child: Text(libelle),
                ),
        ),
      );
    }

    return Row(
      children: [
        bouton('À venir', false),
        const SizedBox(width: 12),
        bouton('Passés', true),
      ],
    );
  }
}

/// Carte commune des deux onglets (maquette 61) : date et badge en haut,
/// départ et arrivée, puis une ligne propre à chaque point de vue.
class CarteAVenir extends StatelessWidget {
  const CarteAVenir({
    super.key,
    required this.date,
    required this.badge,
    required this.depart,
    required this.arrivee,
    this.bas,
    this.onTap,
  });

  final String date;
  final Widget badge;
  final String depart;
  final String arrivee;

  /// Conducteur : passagers et places restantes ; passager : conducteur et
  /// places réservées.
  final Widget? bas;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.schedule,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      date,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  badge,
                ],
              ),
              const SizedBox(height: 10),
              Semantics(
                label: 'De $depart à $arrivee',
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Etape(texte: depart, couleur: AppColors.primary),
                    const SizedBox(height: 4),
                    _Etape(texte: arrivee, couleur: AppColors.textSecondary),
                  ],
                ),
              ),
              if (bas case final bas?) ...[const SizedBox(height: 12), bas],
            ],
          ),
        ),
      ),
    );
  }
}

/// Point de couleur et lieu, en gras (départ vert, arrivée gris).
class _Etape extends StatelessWidget {
  const _Etape({required this.texte, required this.couleur});

  final String texte;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texte,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Badge d'état en haut à droite d'une carte.
class BadgeEtat extends StatelessWidget {
  const BadgeEtat({
    super.key,
    required this.libelle,
    required this.fond,
    required this.couleur,
  });

  final String libelle;
  final Color fond;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        libelle,
        style: TextStyle(
          color: couleur,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
