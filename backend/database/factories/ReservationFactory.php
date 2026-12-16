<?php

namespace Database\Factories;

use App\Models\Reservation;
use App\Models\Trajet;
use App\Models\Utilisateur;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * Par defaut : une demande d'une place, en attente (elle ne retire aucune place, regle 2).
 *
 * @extends Factory<Reservation>
 */
class ReservationFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'nb_places_reservees' => 1,
            'statut_reservation' => Reservation::STATUT_EN_ATTENTE,
            'message_passager' => null,
            'date_reponse' => null,
            'id_passager' => Utilisateur::factory(),
            'id_trajet' => Trajet::factory(),
            'id_point_rdv' => null,
        ];
    }

    /**
     * Demande acceptee : les places sont retirees du trajet, comme le fera l'API au Sprint 3.
     */
    public function acceptee(): static
    {
        return $this->state(fn () => [
            'statut_reservation' => Reservation::STATUT_ACCEPTEE,
            'date_reponse' => now(),
        ])->afterCreating(function (Reservation $reservation) {
            $reservation->trajet()->decrement('nb_places_passagers_libres', $reservation->nb_places_reservees);
        });
    }

    /**
     * Demande refusee par le conducteur.
     */
    public function refusee(): static
    {
        return $this->state(fn () => [
            'statut_reservation' => Reservation::STATUT_REFUSEE,
            'date_reponse' => now(),
        ]);
    }
}
