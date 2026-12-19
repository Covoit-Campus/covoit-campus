<?php

namespace App\Http\Resources;

use App\Models\PointRendezVous;
use App\Models\Trajet;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Itineraire d'un trajet (TS35) : seulement ce que l'ecran itineraire affiche.
 *
 * Distance, duree et heures sont celles enregistrees a la publication, pas recalculees.
 *
 * @mixin Trajet
 */
class ItineraireTrajetResource extends JsonResource
{
    /**
     * Trace de la route, liste de [latitude, longitude] ; null si osrm n'a pas pu le donner.
     *
     * @var list<array{0: float, 1: float}>|null
     */
    public ?array $trace = null;

    /** Raison de l'absence de trace, a afficher sous la carte (E1). */
    public ?string $messageTrace = null;

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id_trajet' => $this->id_trajet,
            'statut_trajet' => $this->statut_trajet,
            'date_heure_depart' => $this->date_heure_depart->toIso8601String(),
            'date_heure_arrivee' => $this->date_heure_arrivee->toIso8601String(),
            'distance_km' => (float) $this->distance_km,
            'duree_estimee_minutes' => $this->duree_estimee_minutes,
            'depart' => [
                'adresse' => $this->adresse_depart,
                'ville' => $this->ville_depart,
                'latitude' => (float) $this->latitude_depart,
                'longitude' => (float) $this->longitude_depart,
                'campus' => $this->campusDepart?->nom_campus,
            ],
            'arrivee' => [
                'adresse' => $this->adresse_arrivee,
                'ville' => $this->ville_arrivee,
                'latitude' => (float) $this->latitude_arrivee,
                'longitude' => (float) $this->longitude_arrivee,
                'campus' => $this->campusArrivee?->nom_campus,
            ],
            // deja tries par ordre de passage (relation du modele)
            'points_rendez_vous' => $this->pointsRendezVous->map(fn (PointRendezVous $point) => [
                'ordre_passage' => $point->ordre_passage,
                'adresse' => $point->adresse_point,
                'latitude' => (float) $point->latitude_point,
                'longitude' => (float) $point->longitude_point,
                'heure_passage' => $point->heure_passage?->toIso8601String(),
            ])->all(),
            'trace' => $this->trace,
            'message_trace' => $this->messageTrace,
        ];
    }
}
