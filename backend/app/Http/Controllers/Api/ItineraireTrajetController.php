<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ItineraireTrajetResource;
use App\Models\Trajet;
use App\Services\TraceTrajet;
use Illuminate\Support\Facades\Gate;

class ItineraireTrajetController extends Controller
{
    /**
     * Consulter l'itineraire d'un trajet.
     *
     * Pour tout membre connecte (scenario 3.5.26) : depart, arrivee et points de rendez-vous dans l'ordre de
     * passage avec leurs coordonnees et heures, distance et duree enregistrees, et le trace de la route
     * (liste de [latitude, longitude]) pour la carte OpenStreetMap.
     *
     * Le trace est demande a OSRM une seule fois par trajet puis garde en cache ; il est recalcule si le
     * depart, l'arrivee ou les points de rendez-vous changent. Si OSRM est indisponible (E1), la reponse
     * arrive quand meme, avec trace a null et message_trace : l'appli affiche l'itineraire en texte.
     *
     * @return ItineraireTrajetResource 200 avec l'itineraire, 401 sans jeton valide, 403 compte suspendu,
     *                                  404 trajet inconnu
     */
    public function __invoke(Trajet $trajet, TraceTrajet $traces): ItineraireTrajetResource
    {
        Gate::authorize('view', $trajet);

        $trajet->load(['pointsRendezVous', 'campusDepart:id_campus,nom_campus', 'campusArrivee:id_campus,nom_campus']);

        $ressource = new ItineraireTrajetResource($trajet);
        [$ressource->trace, $ressource->messageTrace] = $traces->pour($trajet);

        return $ressource;
    }
}
