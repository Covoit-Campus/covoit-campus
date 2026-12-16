<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Campus;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Cache;

class CampusController extends Controller
{
    /**
     * Liste des campus.
     *
     * Sert aux formulaires de recherche et de publication (choisir un campus comme depart ou arrivee).
     * La liste change tres rarement : elle est gardee en cache une journee, et videe des qu'un campus change.
     *
     * @unauthenticated
     */
    public function index(): JsonResponse
    {
        $campus = Cache::remember(Campus::CLE_CACHE, now()->addDay(), function () {
            return Campus::with('universite:id_universite,nom_univ')
                ->orderBy('nom_campus')
                ->get()
                // seulement les champs utiles a l'appli (ecoconception)
                ->map(fn (Campus $c) => [
                    'id_campus' => $c->id_campus,
                    'nom_campus' => $c->nom_campus,
                    'adresse_campus' => $c->adresse_campus,
                    'latitude' => (float) $c->latitude_campus,
                    'longitude' => (float) $c->longitude_campus,
                    'universite' => $c->universite->nom_univ,
                ])
                ->all();
        });

        return response()->json(['data' => $campus]);
    }
}
