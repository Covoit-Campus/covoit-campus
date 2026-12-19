<?php

namespace App\Services;

use App\Exceptions\ItineraireIndisponibleException;
use App\Models\PointRendezVous;
use App\Models\Trajet;
use Illuminate\Support\Facades\Cache;
use Illuminate\Validation\ValidationException;

/**
 * Trace de la route d'un trajet enregistre, pour l'ecran itineraire (TS35, CGT V2 parties 3.5 et 10.1).
 *
 * Ecoconception : osrm n'est appele qu'une fois par trajet, le trace est ensuite lu dans le cache.
 */
class TraceTrajet
{
    // un trajet ne dure que quelques jours : au dela, le trace est recalcule si on le redemande
    const JOURS_DE_CACHE = 30;

    public function __construct(private ItineraireService $itineraires) {}

    /**
     * @return array{0: list<array{0: float, 1: float}>|null, 1: string|null} le trace, ou null avec la raison
     */
    public function pour(Trajet $trajet): array
    {
        $points = $trajet->pointsRendezVous
            ->map(fn (PointRendezVous $point) => [
                'latitude' => (float) $point->latitude_point,
                'longitude' => (float) $point->longitude_point,
            ])
            ->values()
            ->all();
        $depart = ['latitude' => (float) $trajet->latitude_depart, 'longitude' => (float) $trajet->longitude_depart];
        $arrivee = ['latitude' => (float) $trajet->latitude_arrivee, 'longitude' => (float) $trajet->longitude_arrivee];

        // la cle depend des coordonnees : un trajet modifie (TS27) a un nouveau trace
        $cle = 'trace:trajet:'.$trajet->id_trajet.':'.md5((string) json_encode([$depart, $points, $arrivee]));

        $trace = Cache::get($cle);
        if (is_array($trace)) {
            return [$trace, null];
        }

        try {
            $trace = $this->itineraires->calculer($depart, $arrivee, $points)['trace'];
        } catch (ItineraireIndisponibleException $e) {
            // E1 : pas de carte, mais l'appli affiche quand meme les etapes en texte. rien en cache :
            // osrm sera redemande au prochain affichage
            return [null, $e->getMessage()];
        } catch (ValidationException) {
            return [null, ItineraireService::MESSAGE_AUCUNE_ROUTE];
        }

        Cache::put($cle, $trace, now()->addDays(self::JOURS_DE_CACHE));

        return [$trace, null];
    }
}
