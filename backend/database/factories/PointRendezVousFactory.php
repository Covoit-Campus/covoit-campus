<?php

namespace Database\Factories;

use App\Models\PointRendezVous;
use App\Models\Trajet;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<PointRendezVous>
 */
class PointRendezVousFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'adresse_point' => 'Rond-point de la Négresse, 64200 Biarritz',
            'latitude_point' => 43.46470000,
            'longitude_point' => -1.54640000,
            'ordre_passage' => 1,
            'heure_passage' => now()->addDay()->setTime(8, 22),
            'id_trajet' => Trajet::factory(),
        ];
    }
}
