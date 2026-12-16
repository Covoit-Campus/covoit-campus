<?php

namespace App\Http\Resources;

use App\Models\Trajet;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Carbon;

/**
 * Un trajet dans la liste « Mes trajets » (US09) : seulement ce que la liste affiche.
 *
 * L'identifiant sert a ouvrir le detail du trajet (A2, US15). Les relations campusDepart, campusArrivee
 * et reservations (acceptees seulement, avec le passager) sont chargees par le controleur.
 *
 * @mixin Trajet
 */
class MonTrajetResource extends JsonResource
{
    // la maquette 33 montre au plus 3 bulles de passagers
    const BULLES_MAX = 3;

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
            // nom du campus quand le depart ou l'arrivee en est un, sinon null (l'appli affiche la ville)
            'campus_depart' => $this->campusDepart?->nom_campus,
            'campus_arrivee' => $this->campusArrivee?->nom_campus,
            'nb_places_passagers_libres' => $this->nb_places_passagers_libres,
            'statut_trajet' => $this->statut_trajet,
            'nb_passagers_confirmes' => $this->reservations->count(),
            'passagers' => $this->passagers(),
        ];
    }

    /**
     * Prenom et photo des 3 premiers passagers acceptes, pour les bulles de la carte.
     *
     * @return list<array{prenom: string, photo_url: ?string}>
     */
    private function passagers(): array
    {
        $passagers = [];
        foreach ($this->reservations->take(self::BULLES_MAX) as $reservation) {
            $passagers[] = [
                'prenom' => $reservation->passager->prenom,
                'photo_url' => ProfilResource::adressePhoto($reservation->passager->photo_url),
            ];
        }

        return $passagers;
    }
}
