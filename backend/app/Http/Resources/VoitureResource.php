<?php

namespace App\Http\Resources;

use App\Models\Voiture;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Une voiture telle que l'appli la recoit.
 * Renvoyee par POST /voitures et GET /voitures/{plaque} (TS16, TS18), et dans le profil.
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
        // vrai pour le proprietaire : l'appli affiche alors modifier et supprimer (VoiturePolicy)
        $proprietaire = (bool) $request->user()?->can('update', $this->resource);

        // id_conducteur n'est pas renvoye, on sait deja a qui est la voiture
        return [
            // la plaque n'est donnee qu'au proprietaire, un autre membre n'en a pas besoin
            'plaque_immatriculation' => $this->when($proprietaire, $this->plaque_immatriculation),
            'marque' => $this->marque,
            'modele' => $this->modele,
            'annee' => $this->annee,
            'couleur' => $this->couleur,
            'nb_places' => $this->nb_places,
            'vignette_critair' => $this->vignette_critair,
            // adresse complete de la photo, comme pour la photo de profil
            'photo_url_voiture' => ProfilResource::adressePhoto($this->photo_url_voiture),
            'peut_modifier' => $proprietaire,
        ];
    }
}
