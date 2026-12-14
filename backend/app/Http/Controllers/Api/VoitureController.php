<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\VoitureResource;
use App\Models\Voiture;
use Illuminate\Support\Facades\Gate;

class VoitureController extends Controller
{
    /**
     * Consulter un vehicule.
     *
     * Renvoie la fiche d'une voiture a partir de sa plaque, pour tout membre connecte.
     * Le champ peut_modifier dit a l'appli si elle affiche les actions de modification
     * et de suppression (proprietaire, maquette 111) ou non (autre membre, maquette 112).
     *
     * @param  string  $plaque  plaque d'immatriculation, ex : AB-123-CD (minuscules acceptees)
     * @return VoitureResource 200 avec la fiche, 401 sans jeton valide, 404 si la plaque est inconnue
     */
    public function show(string $plaque): VoitureResource
    {
        // les plaques sont rangees en majuscules, on accepte ab-123-cd
        $voiture = Voiture::findOrFail(strtoupper(trim($plaque)));

        Gate::authorize('view', $voiture);

        return new VoitureResource($voiture);
    }
}
