<?php

namespace App\Services;

use App\Exceptions\ItineraireIndisponibleException;
use Carbon\CarbonInterface;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\ValidationException;

/**
 * Calcul d'itineraire par la route avec OSRM (CGT V2 parties 3.5 et 9.4, TS22).
 *
 * Donne la distance, la duree, l'heure de passage a chaque point de rendez-vous et le trace de la route.
 * Rien n'est enregistre ici : la publication (TS23) et la modification (TS24) d'un trajet
 * reutilisent ce service pour remplir distance_km, duree_estimee_minutes et heure_passage.
 */
class ItineraireService
{
    const MESSAGE_AUCUNE_ROUTE = 'Aucun itinéraire routier ne relie ces points.';

    /**
     * @param  array{latitude: float, longitude: float}  $depart
     * @param  array{latitude: float, longitude: float}  $arrivee
     * @param  list<array{latitude: float, longitude: float}>  $pointsRendezVous  dans l'ordre de passage
     * @param  CarbonInterface|null  $dateHeureDepart  sans date, les heures de passage valent null
     * @return array{
     *     distance_km: float,
     *     duree_estimee_minutes: int,
     *     date_heure_depart: string|null,
     *     date_heure_arrivee: string|null,
     *     points_rendez_vous: list<array{ordre_passage: int, latitude_point: float, longitude_point: float, minutes_depuis_depart: int, heure_passage: string|null}>,
     *     trace: list<array{0: float, 1: float}>
     * }
     *
     * @throws ItineraireIndisponibleException osrm injoignable, trop lent ou reponse inattendue (503)
     * @throws ValidationException aucune route ne relie les points (422)
     */
    public function calculer(array $depart, array $arrivee, array $pointsRendezVous = [], ?CarbonInterface $dateHeureDepart = null): array
    {
        $route = $this->demanderRoute([$depart, ...$pointsRendezVous, $arrivee]);

        $distance = self::nombre($route['distance'] ?? null);
        $duree = self::nombre($route['duration'] ?? null);

        // un troncon (leg) par portion : depart -> point 1, point 1 -> point 2, ..., dernier point -> arrivee
        $troncons = is_array($route['legs'] ?? null) ? array_values($route['legs']) : [];

        $points = [];
        $cumul = 0.0;
        foreach ($pointsRendezVous as $index => $point) {
            $troncon = $troncons[$index] ?? null;
            $cumul += is_array($troncon) ? self::nombre($troncon['duration'] ?? null) : 0.0;

            $points[] = [
                'ordre_passage' => $index + 1,
                'latitude_point' => $point['latitude'],
                'longitude_point' => $point['longitude'],
                'minutes_depuis_depart' => (int) round($cumul / 60),
                'heure_passage' => self::heure($dateHeureDepart, $cumul),
            ];
        }

        return [
            'distance_km' => round($distance / 1000, 2),
            'duree_estimee_minutes' => (int) ceil($duree / 60),
            'date_heure_depart' => $dateHeureDepart?->toIso8601String(),
            'date_heure_arrivee' => self::heure($dateHeureDepart, $duree),
            'points_rendez_vous' => $points,
            'trace' => self::trace($route['geometry'] ?? null),
        ];
    }

    /**
     * Appelle osrm et renvoie la premiere route proposee.
     *
     * @param  list<array{latitude: float, longitude: float}>  $points  depart, points de rendez-vous, arrivee
     * @return array<mixed>
     */
    private function demanderRoute(array $points): array
    {
        // osrm attend longitude,latitude (dans cet ordre), points separes par des points-virgules
        $coordonnees = implode(';', array_map(
            fn (array $point): string => $point['longitude'].','.$point['latitude'],
            $points,
        ));
        $adresse = rtrim((string) config('services.osrm.url'), '/')
            .'/route/v1/'.(string) config('services.osrm.profil', 'driving').'/'.$coordonnees;

        try {
            $reponse = Http::acceptJson()
                ->withUserAgent('CovoitCampus/1.0 (projet universitaire)')
                ->timeout((int) config('services.osrm.delai', 5))
                ->get($adresse, [
                    // trace simplifie : assez precis pour la carte, bien plus leger (ecoconception)
                    'overview' => 'simplified',
                    'geometries' => 'geojson',
                    'steps' => 'false',
                ]);
        } catch (ConnectionException $e) {
            Log::warning('OSRM injoignable : '.$e->getMessage());
            throw new ItineraireIndisponibleException($e);
        }

        $code = $reponse->json('code');

        // aucune route ne relie les points (ex : une ile sans pont) : c'est la saisie, pas une panne
        if (in_array($code, ['NoRoute', 'NoSegment'], true)) {
            throw ValidationException::withMessages(['itineraire' => [self::MESSAGE_AUCUNE_ROUTE]]);
        }

        $route = $reponse->json('routes.0');
        if (! $reponse->successful() || $code !== 'Ok' || ! is_array($route)) {
            Log::warning('OSRM : réponse inattendue (HTTP '.$reponse->status().')');
            throw new ItineraireIndisponibleException;
        }

        return $route;
    }

    /**
     * Heure de passage : depart + duree en secondes, au format ISO 8601 (null sans date de depart).
     */
    private static function heure(?CarbonInterface $depart, float $secondes): ?string
    {
        return $depart?->copy()->addSeconds((int) round($secondes))->toIso8601String();
    }

    /**
     * Trace geojson d'osrm ([longitude, latitude]) converti en [latitude, longitude] pour la carte de l'appli.
     *
     * @return list<array{0: float, 1: float}>
     */
    private static function trace(mixed $geometrie): array
    {
        $coordonnees = is_array($geometrie) && is_array($geometrie['coordinates'] ?? null)
            ? $geometrie['coordinates']
            : [];

        $trace = [];
        foreach ($coordonnees as $coordonnee) {
            if (is_array($coordonnee) && isset($coordonnee[0], $coordonnee[1])) {
                $trace[] = [self::nombre($coordonnee[1]), self::nombre($coordonnee[0])];
            }
        }

        return $trace;
    }

    private static function nombre(mixed $valeur): float
    {
        return is_numeric($valeur) ? (float) $valeur : 0.0;
    }
}
