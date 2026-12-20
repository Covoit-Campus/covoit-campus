import 'package:flutter/material.dart';

import '../models/heure.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

// Choix d'une date et d'une heure, partagé par la publication (TS24) et la
// recherche de trajets (TS32) pour qu'elles aient le même rendu.

const _nomsMois = [
  'Janvier',
  'Février',
  'Mars',
  'Avril',
  'Mai',
  'Juin',
  'Juillet',
  'Août',
  'Septembre',
  'Octobre',
  'Novembre',
  'Décembre',
];

/// Calendrier du mois, lundi en premier : un jour entre [premier] et
/// [dernier] se choisit d'un toucher.
class Calendrier extends StatefulWidget {
  const Calendrier({
    super.key,
    required this.selection,
    required this.premier,
    required this.dernier,
    required this.onChoisir,
  });

  final DateTime selection;
  final DateTime premier;
  final DateTime dernier;
  final ValueChanged<DateTime> onChoisir;

  @override
  State<Calendrier> createState() => _CalendrierState();
}

class _CalendrierState extends State<Calendrier> {
  late DateTime _affiche = DateTime(
    widget.selection.year,
    widget.selection.month,
  );

  bool get _moisPrecedentPossible =>
      _affiche.isAfter(DateTime(widget.premier.year, widget.premier.month));

  bool get _moisSuivantPossible =>
      _affiche.isBefore(DateTime(widget.dernier.year, widget.dernier.month));

  void _changerMois(int ecart) => setState(
    () => _affiche = DateTime(_affiche.year, _affiche.month + ecart),
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // lundi en premier : nombre de cases vides avant le 1er du mois
    final decalage = _affiche.weekday - 1;
    final nbJours = DateTime(_affiche.year, _affiche.month + 1, 0).day;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_nomsMois[_affiche.month - 1]} ${_affiche.year}',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_left),
              tooltip: 'Mois précédent',
              onPressed: _moisPrecedentPossible ? () => _changerMois(-1) : null,
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              tooltip: 'Mois suivant',
              onPressed: _moisSuivantPossible ? () => _changerMois(1) : null,
            ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final jour in const [
              'Lun',
              'Mar',
              'Mer',
              'Jeu',
              'Ven',
              'Sam',
              'Dim',
            ])
              Center(
                child: Text(
                  jour,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            for (var i = 0; i < decalage; i++) const SizedBox.shrink(),
            for (var numero = 1; numero <= nbJours; numero++)
              _Jour(
                date: DateTime(_affiche.year, _affiche.month, numero),
                selection: widget.selection,
                premier: widget.premier,
                dernier: widget.dernier,
                onChoisir: widget.onChoisir,
              ),
          ],
        ),
      ],
    );
  }
}

class _Jour extends StatelessWidget {
  const _Jour({
    required this.date,
    required this.selection,
    required this.premier,
    required this.dernier,
    required this.onChoisir,
  });

  final DateTime date;
  final DateTime selection;
  final DateTime premier;
  final DateTime dernier;
  final ValueChanged<DateTime> onChoisir;

  @override
  Widget build(BuildContext context) {
    final possible = !date.isBefore(premier) && !date.isAfter(dernier);
    final choisi = date == selection;
    final aujourdHui = date == premier;

    return Semantics(
      label: '${date.day} ${_nomsMois[date.month - 1]}',
      selected: choisi,
      button: possible,
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: possible ? () => onChoisir(date) : null,
        child: Container(
          margin: const EdgeInsets.all(4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: choisi
                ? AppColors.primary
                : aujourdHui
                ? AppColors.primaryLight
                : null,
          ),
          child: Text(
            '${date.day}',
            style: TextStyle(
              color: choisi
                  ? AppColors.white
                  : possible
                  ? AppColors.textPrimary
                  : AppColors.border,
              fontWeight: choisi ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

/// Grille des heures proposées (débuts ou fins de cours).
class HeuresProposees extends StatelessWidget {
  const HeuresProposees({
    super.key,
    required this.heures,
    required this.choisie,
    required this.onChoisir,
  });

  final List<Heure> heures;
  final Heure? choisie;
  final ValueChanged<Heure> onChoisir;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.4,
      children: [
        for (final h in heures)
          CaseChoix(
            texte: texteHeure(h),
            choisi: h == choisie,
            onTap: () => onChoisir(h),
          ),
      ],
    );
  }
}

/// Heures et minutes au choix, dans deux listes déroulantes.
class HeurePrecise extends StatelessWidget {
  const HeurePrecise({super.key, required this.heure, required this.onChanged});

  final Heure heure;
  final ValueChanged<Heure> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ListeNombres(
          libelle: 'Heures',
          valeur: heure.heure,
          valeurs: [for (var h = 0; h < 24; h++) h],
          onChanged: (h) => onChanged((heure: h, minute: heure.minute)),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            ':',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
        ),
        _ListeNombres(
          libelle: 'Minutes',
          valeur: heure.minute,
          valeurs: [
            for (var m = 0; m < 60; m += 5) m,
            // minute déjà choisie hors des pas de 5 minutes
            if (heure.minute % 5 != 0) heure.minute,
          ],
          onChanged: (m) => onChanged((heure: heure.heure, minute: m)),
        ),
      ],
    );
  }
}

/// Case à choisir (heure fréquente ou « Autre heure… »).
class CaseChoix extends StatelessWidget {
  const CaseChoix({
    super.key,
    required this.texte,
    required this.choisi,
    required this.onTap,
  });

  final String texte;
  final bool choisi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: choisi,
      button: true,
      child: Material(
        color: choisi ? AppColors.primaryLight : AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          side: BorderSide(
            color: choisi ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: onTap,
          child: Center(
            child: Text(
              texte,
              style: TextStyle(
                color: choisi ? AppColors.primary : AppColors.textPrimary,
                fontWeight: choisi ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Grande case avec une liste déroulante (heures ou minutes).
class _ListeNombres extends StatelessWidget {
  const _ListeNombres({
    required this.libelle,
    required this.valeur,
    required this.valeurs,
    required this.onChanged,
  });

  final String libelle;
  final int valeur;
  final List<int> valeurs;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.primary, width: 2),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: valeur,
          menuMaxHeight: 300,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
          items: [
            for (final v in valeurs)
              DropdownMenuItem(
                value: v,
                child: Text(
                  v.toString().padLeft(2, '0'),
                  semanticsLabel: '$v $libelle',
                ),
              ),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}
