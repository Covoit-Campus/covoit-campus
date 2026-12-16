import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Carte d'un trajet (TS22, CGT V2 parties 3.5 et 9.4), réutilisable :
/// tuiles OpenStreetMap, tracé de la route, départ, arrivée et points de
/// rendez-vous numérotés. Utilisée par TS23, TS24, TS27, TS28, TS35 et TS36.
///
/// Les tuiles sont mises en cache par flutter_map (cache intégré, activé par
/// défaut sur Android et iOS depuis la version 8.2) : moins de téléchargements,
/// et respect des règles d'utilisation des serveurs OpenStreetMap.
class CarteTrajet extends StatelessWidget {
  const CarteTrajet({
    super.key,
    required this.depart,
    required this.arrivee,
    this.pointsRendezVous = const [],
    this.trace = const [],
    this.hauteur = 240,
    this.interactive = true,
    this.avecFondDeCarte = true,
  });

  final LatLng depart;
  final LatLng arrivee;

  /// Dans l'ordre de passage : numérotés 1, 2, 3...
  final List<LatLng> pointsRendezVous;

  /// Tracé renvoyé par l'API (Itineraire.trace). Vide : pas de ligne.
  final List<LatLng> trace;

  final double hauteur;

  /// false : carte figée (ex. aperçu dans une liste).
  final bool interactive;

  /// false seulement dans les tests : pas de téléchargement de tuiles.
  final bool avecFondDeCarte;

  static const urlTuiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const attribution = '© OpenStreetMap contributors';

  @override
  Widget build(BuildContext context) {
    final nbPoints = pointsRendezVous.length;
    final description = nbPoints == 0
        ? 'Carte du trajet : départ et arrivée'
        : 'Carte du trajet : départ, $nbPoints point${nbPoints > 1 ? 's' : ''} '
              'de rendez-vous et arrivée';

    return Semantics(
      label: description,
      container: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: SizedBox(
          height: hauteur,
          child: FlutterMap(
            options: MapOptions(
              // Cadre la carte pour voir tout le trajet.
              initialCameraFit: CameraFit.coordinates(
                coordinates: [depart, ...pointsRendezVous, arrivee, ...trace],
                padding: const EdgeInsets.all(40),
                maxZoom: 16,
              ),
              interactionOptions: InteractionOptions(
                flags: interactive
                    ? InteractiveFlag.all & ~InteractiveFlag.rotate
                    : InteractiveFlag.none,
              ),
            ),
            children: [
              if (avecFondDeCarte)
                TileLayer(
                  urlTemplate: urlTuiles,
                  // Exigé par les règles d'utilisation d'OpenStreetMap.
                  userAgentPackageName: 'fr.iutbayonne.covoit_campus',
                ),
              if (trace.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: trace,
                      strokeWidth: 5,
                      color: AppColors.primary,
                      borderStrokeWidth: 2,
                      borderColor: AppColors.white,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: depart,
                    width: 24,
                    height: 24,
                    child: const _MarqueurDepart(key: Key('marqueur-depart')),
                  ),
                  for (final (index, point) in pointsRendezVous.indexed)
                    Marker(
                      point: point,
                      width: 28,
                      height: 28,
                      child: _MarqueurRendezVous(
                        numero: index + 1,
                        key: Key('marqueur-rdv-${index + 1}'),
                      ),
                    ),
                  Marker(
                    point: arrivee,
                    width: 40,
                    height: 40,
                    // La pointe de l'épingle sur le point d'arrivée.
                    alignment: Alignment.topCenter,
                    child: const _MarqueurArrivee(key: Key('marqueur-arrivee')),
                  ),
                ],
              ),
              const _Attribution(),
            ],
          ),
        ),
      ),
    );
  }
}

class _MarqueurDepart extends StatelessWidget {
  const _MarqueurDepart({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Départ',
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.white, width: 4),
          boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)],
        ),
      ),
    );
  }
}

class _MarqueurRendezVous extends StatelessWidget {
  const _MarqueurRendezVous({super.key, required this.numero});

  final int numero;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Point de rendez-vous $numero',
      child: ExcludeSemantics(
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 2),
            boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)],
          ),
          child: Text(
            '$numero',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _MarqueurArrivee extends StatelessWidget {
  const _MarqueurArrivee({super.key});

  @override
  Widget build(BuildContext context) {
    return const Icon(
      Icons.location_on,
      size: 40,
      color: AppColors.textPrimary,
      semanticLabel: 'Arrivée',
    );
  }
}

/// Mention obligatoire des tuiles OpenStreetMap, en bas à droite.
class _Attribution extends StatelessWidget {
  const _Attribution();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomRight,
      child: Container(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          CarteTrajet.attribution,
          style: TextStyle(fontSize: 11, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
