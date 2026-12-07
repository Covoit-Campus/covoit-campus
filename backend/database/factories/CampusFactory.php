<?php

namespace Database\Factories;

use App\Models\Campus;
use App\Models\Universite;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Campus>
 */
class CampusFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'nom_campus' => 'Campus '.fake()->unique()->lastName(),
            'adresse_campus' => fake()->streetAddress(),
            // autour de Bayonne
            'latitude_campus' => fake()->randomFloat(8, 43.40, 43.55),
            'longitude_campus' => fake()->randomFloat(8, -1.60, -1.40),
            'id_universite' => Universite::factory(),
        ];
    }
}
