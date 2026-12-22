<?php

namespace App\Http\Resources;

use App\Models\Reservation;
use App\Models\Trajet;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Une reservation dans la liste « Mes reservations » (US17) : seulement ce que la liste affiche.
 *
 * Les relations trajet (avec campus et conducteur) et pointRendezVous sont chargees par le controleur.
 * a_venir separe les reservations a venir des passees (maquettes 61 et 63).
 *
 * @mixin Reservation
 */
class MaReservationResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        /** @var Trajet $trajet */
        $trajet = $this->trajet;

        return [
            'id_reservation' => $this->id_reservation,
            'statut_reservation' => $this->statut_reservation,
            'nb_places_reservees' => $this->nb_places_reservees,
            'a_venir' => $trajet->statut_trajet === Trajet::STATUT_PUBLIE && $trajet->date_heure_depart->isFuture(),
            'lieu_montee' => $this->lieuMontee($trajet),
            'trajet' => [
                'id_trajet' => $trajet->id_trajet,
                'date_heure_depart' => $trajet->date_heure_depart->toIso8601String(),
                'date_heure_arrivee' => $trajet->date_heure_arrivee->toIso8601String(),
                'ville_depart' => $trajet->ville_depart,
                'ville_arrivee' => $trajet->ville_arrivee,
                // nom du campus quand le depart ou l'arrivee en est un, sinon null (l'appli affiche la ville)
                'campus_depart' => $trajet->campusDepart?->nom_campus,
                'campus_arrivee' => $trajet->campusArrivee?->nom_campus,
                'statut_trajet' => $trajet->statut_trajet,
                'conducteur' => [
                    'prenom' => $trajet->conducteur->prenom,
                    'photo_url' => ProfilResource::adressePhoto($trajet->conducteur->photo_url),
                ],
            ],
        ];
    }

    /**
     * Ou le passager monte : son point de rendez-vous, sinon le depart du trajet.
     * heure vaut null si l'heure de passage au point n'a pas ete calculee.
     *
     * @return array{au_depart: bool, adresse: string, heure: string|null}
     */
    private function lieuMontee(Trajet $trajet): array
    {
        if ($this->id_point_rdv === null) {
            return [
                'au_depart' => true,
                'adresse' => $trajet->adresse_depart,
                'heure' => $trajet->date_heure_depart->toIso8601String(),
            ];
        }

        $point = $this->pointRendezVous;

        return [
            'au_depart' => false,
            'adresse' => $point->adresse_point,
            'heure' => $point->heure_passage?->toIso8601String(),
        ];
    }
}
