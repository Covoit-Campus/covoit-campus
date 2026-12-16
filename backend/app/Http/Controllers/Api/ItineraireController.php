<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\CalculerItineraireRequest;
use App\Services\ItineraireService;
use Illuminate\Http\JsonResponse;

class ItineraireController extends Controller
{
    /**
     * Calculer un itineraire (apercu).
     *
     * Calcule avec OSRM la distance, la duree, l'heure de passage a chaque point de rendez-vous et le trace
     * de la route, sans rien enregistrer : sert a l'apercu avant de publier ou de modifier un trajet (TS23, TS24).
     * Coordonnees en degres decimaux, points de rendez-vous dans l'ordre de passage (5 au maximum).
     * Sans date_heure_depart, les heures valent null. Le trace est une liste de [latitude, longitude].
     *
     * @return JsonResponse 200 avec l'itineraire, 422 si la saisie est invalide ou si aucune route ne relie
     *                      les points, 401 sans jeton valide, 503 si le calcul (OSRM) est indisponible
     */
    public function __invoke(CalculerItineraireRequest $request, ItineraireService $itineraires): JsonResponse
    {
        $itineraire = $itineraires->calculer(
            $request->depart(),
            $request->arrivee(),
            $request->pointsRendezVous(),
            $request->date('date_heure_depart'),
        );

        return response()->json(['data' => $itineraire]);
    }
}
