<?php

namespace App\Http\Resources;

use App\Models\Voiture;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Une voiture telle que l'appli la recoit.
 * Servira aussi pour POST /voitures et GET /voitures/{plaque} (TS16, TS18).
 *
 * @mixin Voiture
 */
class VoitureResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        // id_conducteur n'est pas renvoye, on sait deja a qui est la voiture
        return [
            'plaque_immatriculation' => $this->plaque_immatriculation,
            'marque' => $this->marque,
            'modele' => $this->modele,
            'annee' => $this->annee,
            'couleur' => $this->couleur,
            'nb_places' => $this->nb_places,
            'vignette_critair' => $this->vignette_critair,
            'photo_url_voiture' => $this->photo_url_voiture,
            // vrai pour le proprietaire : l'appli affiche alors modifier et supprimer (VoiturePolicy)
            'peut_modifier' => (bool) $request->user()?->can('update', $this->resource),
        ];
    }
}
