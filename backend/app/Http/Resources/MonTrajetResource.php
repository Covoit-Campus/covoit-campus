<?php

namespace App\Http\Resources;

use App\Models\Trajet;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Carbon;

/**
 * Un trajet dans la liste « Mes trajets » (US09) : seulement ce que la liste affiche.
 *
 * L'identifiant sert a ouvrir le detail du trajet (A2, US15).
 *
 * @mixin Trajet
 */
class MonTrajetResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id_trajet' => $this->id_trajet,
            'date_heure_depart' => Carbon::parse($this->date_heure_depart)->toIso8601String(),
            'ville_depart' => $this->ville_depart,
            'ville_arrivee' => $this->ville_arrivee,
            'nb_places_passagers_libres' => $this->nb_places_passagers_libres,
            'statut_trajet' => $this->statut_trajet,
        ];
    }
}
