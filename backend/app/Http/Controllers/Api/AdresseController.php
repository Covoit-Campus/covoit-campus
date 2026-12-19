<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\SuggererAdressesRequest;
use App\Http\Resources\AdresseResource;
use App\Services\AdresseService;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class AdresseController extends Controller
{
    /**
     * Suggerer des adresses.
     *
     * Suggestions pendant la saisie d'une adresse, demandees a l'API de geocodage de l'IGN : 5 au maximum,
     * celles du Pays basque et des Landes d'abord. Les champs suivent ceux de la publication d'un trajet
     * (libelle pour adresse_depart, ville pour ville_depart...). Une liste vide signifie « adresse introuvable ».
     * L'appli attend 3 caracteres et 300 ms sans frappe avant d'appeler cette route.
     * Route publique : la recherche de trajets marche aussi sans connexion (TS32).
     *
     * @unauthenticated
     *
     * @return AnonymousResourceCollection<AdresseResource> 200 avec les suggestions, 422 si q fait moins de 3 caracteres,
     *                                                      429 apres 60 appels en une minute (par membre, ou par adresse IP sans jeton),
     *                                                      503 si l'IGN est indisponible
     */
    public function index(SuggererAdressesRequest $request, AdresseService $adresses): AnonymousResourceCollection
    {
        return AdresseResource::collection($adresses->suggerer((string) $request->validated('q')));
    }
}
