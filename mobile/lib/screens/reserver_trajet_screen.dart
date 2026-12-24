import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/ma_reservation.dart';
import '../models/trajet_detail.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_messages.dart';
import '../theme/app_theme.dart';
import '../view_models/reserver_trajet_view_model.dart';
import 'mes_reservations.dart' show BadgeReservation;
import 'mes_trajets_screen.dart' show dateCourte;

/// Écran « Récapitulatif » (US16, scénario 3.5.16, maquette 58), ouvert par
/// « Réserver ce trajet » : trajet, conducteur, nombre de places, lieu de
/// montée, puis « Confirmer la réservation ».
///
/// Une fois la demande envoyée, le même écran affiche la confirmation
/// (maquette 59). Revenir en arrière avant n'envoie rien (A1).
class ReserverTrajetScreen extends StatelessWidget {
  const ReserverTrajetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReserverTrajetViewModel>();

    return switch (vm.reservation) {
      final reservation? => _DemandeEnvoyee(
        reservation: reservation,
        conducteur: vm.trajet.conducteur.nomCourt,
      ),
      null => _Recapitulatif(vm: vm),
    };
  }
}

/// « Demain • Départ à 08:15 ».
String _dateDepart(DateTime depart) =>
    dateCourte(depart, DateTime.now()).replaceFirst(' • ', ' • Départ à ');

class _Recapitulatif extends StatelessWidget {
  const _Recapitulatif({required this.vm});

  final ReserverTrajetViewModel vm;

  @override
  Widget build(BuildContext context) {
    final trajet = vm.trajet;
    // sans numero, l'api ne saurait pas quel point est choisi
    final points = [
      for (final p in trajet.pointsRendezVous)
        if (p.id != null) p,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Récapitulatif')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Semantics(
            header: true,
            child: Text(
              'Vérifiez vos détails',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 12),
          _CarteTrajet(trajet: trajet),
          const SizedBox(height: 12),
          _CarteConducteur(trajet: trajet),
          const SizedBox(height: 12),
          _CartePlaces(vm: vm),
          if (vm.erreur case final erreur?) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: vm.placesInsuffisantes
                  ? _PlacesInsuffisantes(message: erreur)
                  : ErrorMessage(erreur),
            ),
          ],
          if (points.isNotEmpty) ...[
            const SizedBox(height: 20),
            _LieuMontee(vm: vm, points: points),
          ],
          const SizedBox(height: 16),
          const Text(
            'Notre plateforme universitaire est 100% gratuite et sans frais '
            'cachés pour tous les étudiants.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
      bottomNavigationBar: _Boutons(
        children: [
          FilledButton(
            onPressed: vm.peutConfirmer ? vm.confirmer : null,
            child: vm.envoi
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      semanticsLabel: 'Envoi de la demande',
                    ),
                  )
                : const Text('Confirmer la réservation'),
          ),
        ],
      ),
    );
  }
}

/// Boutons toujours visibles en bas de l'écran.
class _Boutons extends StatelessWidget {
  const _Boutons({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// « Bidart → Campus Montaury ».
class _DepartArrivee extends StatelessWidget {
  const _DepartArrivee({required this.depart, required this.arrivee});

  final String depart;
  final String arrivee;

  @override
  Widget build(BuildContext context) {
    Widget lieu(String nom) => Flexible(
      child: Text(
        nom,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    return Semantics(
      label: 'De $depart à $arrivee',
      excludeSemantics: true,
      child: Row(
        children: [
          lieu(depart),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(
              Icons.arrow_forward,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ),
          lieu(arrivee),
        ],
      ),
    );
  }
}

class _CarteTrajet extends StatelessWidget {
  const _CarteTrajet({required this.trajet});

  final TrajetDetail trajet;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'TRAJET',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            _DepartArrivee(
              depart: trajet.depart.nom,
              arrivee: trajet.arrivee.nom,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _dateDepart(trajet.dateHeureDepart),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CarteConducteur extends StatelessWidget {
  const _CarteConducteur({required this.trajet});

  final TrajetDetail trajet;

  @override
  Widget build(BuildContext context) {
    final conducteur = trajet.conducteur;
    final photo = conducteur.photoUrl;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            ExcludeSemantics(
              child: CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primaryLight,
                foregroundImage: photo == null ? null : NetworkImage(photo),
                child: Text(
                  conducteur.initiale,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conducteur.nomCourt,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Conducteur • ${trajet.voiture.marque} '
                    '${trajet.voiture.modele}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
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

/// « Nombre de passagers » avec - et +, bordure rouge s'il n'y a plus assez
/// de places (A2).
class _CartePlaces extends StatelessWidget {
  const _CartePlaces({required this.vm});

  final ReserverTrajetViewModel vm;

  @override
  Widget build(BuildContext context) {
    final insuffisant = vm.placesInsuffisantes;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: BorderSide(
          color: insuffisant ? AppColors.error : AppColors.border,
          width: insuffisant ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Nombre de passagers',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              onPressed: vm.peutRetirer ? vm.retirerPlace : null,
              tooltip: 'Retirer une place',
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 28,
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '${vm.places}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: vm.peutAjouter ? vm.ajouterPlace : null,
              tooltip: 'Ajouter une place',
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ),
    );
  }
}

/// A2 : encart rouge « Places insuffisantes ».
class _PlacesInsuffisantes extends StatelessWidget {
  const _PlacesInsuffisantes({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error, color: AppColors.errorText, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                const Text(
                  'Places insuffisantes',
                  style: TextStyle(
                    color: AppColors.errorText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(message, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Choix du lieu de montée : le départ ou un point de rendez-vous.
class _LieuMontee extends StatelessWidget {
  const _LieuMontee({required this.vm, required this.points});

  final ReserverTrajetViewModel vm;
  final List<PointRendezVous> points;

  /// Valeur du bouton « départ » ; les points commencent à 1.
  static const _depart = 0;

  @override
  Widget build(BuildContext context) {
    final trajet = vm.trajet;
    final choix = vm.point?.id ?? _depart;

    void choisir(int? id) =>
        vm.choisirPoint(points.where((point) => point.id == id).firstOrNull);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: const Text(
            'Où montez-vous ?',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
        ),
        const SizedBox(height: 10),
        RadioGroup<int>(
          groupValue: choix,
          onChanged: choisir,
          child: Column(
            spacing: 10,
            children: [
              _Lieu(
                valeur: _depart,
                choisi: choix == _depart,
                titre: 'Au départ',
                adresse: trajet.depart.adresse,
                heure: trajet.dateHeureDepart,
                onTap: () => choisir(_depart),
              ),
              for (final point in points)
                _Lieu(
                  valeur: point.id!,
                  choisi: choix == point.id,
                  titre: 'Point de rendez-vous ${point.ordre}',
                  adresse: point.adresse,
                  heure: point.heurePassage,
                  onTap: () => choisir(point.id),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Un lieu de montée : heure, nom et adresse, bordure verte s'il est choisi.
class _Lieu extends StatelessWidget {
  const _Lieu({
    required this.valeur,
    required this.choisi,
    required this.titre,
    required this.adresse,
    required this.onTap,
    this.heure,
  });

  final int valeur;
  final bool choisi;
  final String titre;
  final String adresse;
  final DateTime? heure;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final heure = this.heure;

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
          padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      heure == null
                          ? titre
                          : '${TimeOfDay.fromDateTime(heure).format24()}'
                                ' • $titre',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      adresse,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Radio<int>(value: valeur),
            ],
          ),
        ),
      ),
    );
  }
}

extension on TimeOfDay {
  /// « 08:05 », quel que soit le réglage du téléphone.
  String format24() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

/// « Demande envoyée ! » (maquette 59) : la demande attend le conducteur.
class _DemandeEnvoyee extends StatelessWidget {
  const _DemandeEnvoyee({required this.reservation, required this.conducteur});

  final MaReservation reservation;
  final String conducteur;

  @override
  Widget build(BuildContext context) {
    final trajet = reservation.trajet;
    final plusieurs = reservation.nbPlaces > 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Réservation')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.primaryLight,
              child: Icon(
                Icons.check_circle_outline,
                size: 44,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              'Demande envoyée !',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Votre demande a été transmise à $conducteur '
            '${plusieurs ? 'Vos places seront réservées' : 'Votre place sera réservée'}'
            ' dès que le conducteur aura accepté.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DepartArrivee(
                    depart: trajet.depart,
                    arrivee: trajet.arrivee,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_dateDepart(trajet.dateHeureDepart)} • '
                    '${plusieurs ? '${reservation.nbPlaces} places' : '1 place'}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Expanded(child: Text('État de la demande')),
                      BadgeReservation(reservation: reservation),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.infoLight,
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.notifications_outlined,
                  color: AppColors.info,
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Vous recevrez une notification dès que le conducteur '
                    'aura accepté ou refusé votre demande.',
                    style: TextStyle(color: AppColors.info, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _Boutons(
        children: [
          FilledButton(
            onPressed: () => context.go(
              AppRoutes.trajetsApresReservation(reservation.idReservation),
            ),
            child: const Text('Voir mes réservations'),
          ),
          OutlinedButton(
            onPressed: () => context.go(AppRoutes.home),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
            ),
            child: const Text("Retour à l'accueil"),
          ),
        ],
      ),
    );
  }
}
