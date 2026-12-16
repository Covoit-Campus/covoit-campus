<?php

namespace Database\Factories;

use App\Models\Annulation;
use App\Models\Trajet;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * Par defaut : l'annulation d'un trajet.
 *
 * @extends Factory<Annulation>
 */
class AnnulationFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'motif_annulation' => 'Changement de plans',
            'type_annulation' => Annulation::TYPE_TRAJET,
            'id_trajet' => Trajet::factory(),
            'id_reservation' => null,
        ];
    }
}
