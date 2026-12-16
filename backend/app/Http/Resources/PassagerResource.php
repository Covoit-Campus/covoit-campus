<?php

namespace App\Http\Resources;

use App\Models\PointRendezVous;
use App\Models\Reservation;
use DateTimeInterface;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Carbon;

/**
 * Un passager accepte sur un trajet, vu par le conducteur (TS37, scenario 3.5.42).
 *
 * @mixin Reservation
 */
class PassagerResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id_reservation' => $this->id_reservation,
            'id_passager' => $this->passager->id_utilisateur,
            'prenom' => $this->passager->prenom,
            'nom' => $this->passager->nom,
            'photo_url' => ProfilResource::adressePhoto($this->passager->photo_url),
            'nb_places_reservees' => $this->nb_places_reservees,
            'point_rendez_vous' => self::point($this->pointRendezVous),
            // la notation arrive en V2 : le champ est deja la pour que l'appli n'ait pas a changer
            'note' => null,
        ];
    }

    /**
     * Point ou monte le passager, null s'il monte au depart du trajet.
     *
     * @return array{ordre_passage: int, adresse_point: string, heure_passage: string|null}|null
     */
    private static function point(?PointRendezVous $point): ?array
    {
        if ($point === null) {
            return null;
        }

        return [
            'ordre_passage' => (int) $point->ordre_passage,
            'adresse_point' => (string) $point->adresse_point,
            'heure_passage' => self::iso($point->heure_passage),
        ];
    }

    private static function iso(DateTimeInterface|string|null $date): ?string
    {
        return $date === null ? null : Carbon::parse($date)->toIso8601String();
    }
}
